"""Decade crop parameter sets (cultivar + general management eras), 1980s-2020s. (2026-12-03)

Why: one bm_e / harv_idx per crop cannot cover 1979-2026. Soybean bm_e 12 fits the 1966-95 plots while MS-Tippah's
farm-tuned ~18 fits 2016-21; the ratio (1.50) matches the US yield-trend ratio 1980s -> 2010s (1.48).

How: each cash crop gets one plants.plt entry per decade (corn80, corn90, corn00, corn10, corn20; same for soyb, cots,
pnut, wwht), copied from the crop's own row after params.apply has set it. management.sch plnt / harv / kill / hvkl ops
are relabelled by year (year = time.sim start + number of 'skip' lines before the op); plant.ini lists the new names.
SWAT+ applies calibration.cal changes once at the start, so a time-varying parameter needs separate plant entries.
Years before 1980 use the 1980s set (spin-ups from 1979; Old Rotation / Holly Springs / Watkinsville history before
that is not extrapolated); years from 2020 use the 2020s set.

Factors: yield ratio r = T(decade) / T(reference decade), T = linear trend of US yield per harvested acre 1975-2025
(NASS Crop Production Historical Track Records, Apr 2026, croptr26: corn grain, soybeans, upland cotton (to 2022),
peanuts, winter wheat; tune/nass_us_yields.csv), at decade midpoints (2020s: 2022.5), for corn and soybean; SE state
trends (GA, AL, MS; tune/nass_state_yields.csv) for cotton, peanut and wheat (SOURCE_BY_CROP). SE corn / soybean trends
also carry the spread of irrigation, which the site schedules represent explicitly, so those two use the US trend.
The ratio is split between radiation-use efficiency and partitioning:
    bm_e, bm_e_hi  x r**s        harv_idx  x r**(1 - s)
s = share of the yield gain from biomass (assumed, flagged): corn 0.75 (hybrid gains mostly biomass / stress tolerance,
HI up modestly), soybean 0.5, peanut 0.5, wheat 0.5, cotton 1/3 (gains largely partitioning / lint fraction).
Reference decade = the era the crop's current value was fitted to: cotton, peanut, corn 2000s (Gibbs 1999-2010,
Shorter 2000-06); soybean 1980s (bm_e 12, 1966-95 plots); wheat 2010s (untuned template). A site file 'era_ref.cfg'
("crop decade" per line) overrides the reference (MS-Tippah: soyb, corn 2010s, tuned to 2016-21).
The base rows (corn, soyb, ...) stay in plants.plt at reference-decade values, so a schedule written after apply()
(e.g. tune scripts that rewrite management.sch) still runs, on reference-decade parameters.
Off switch: ERAS = False, or env ERAS=0. env ERAS_UNIT=1 sets every factor to 1 (identity test).
"""
import os, re
import numpy as np, pandas as pd

ERAS = True
DECADES = (1980, 1990, 2000, 2010, 2020)
MID = {1980: 1984.5, 1990: 1994.5, 2000: 2004.5, 2010: 2014.5, 2020: 2022.5}
NASS_COL = {"corn": "corn", "soyb": "soybean", "cots": "cotton", "pnut": "peanut", "wwht": "wheat"}
SPLIT = {"corn": 0.75, "soyb": 0.5, "cots": 1 / 3, "pnut": 0.5, "wwht": 0.5}
REF = {"corn": 2000, "cots": 2000, "pnut": 2000, "soyb": 1980, "wwht": 2010}
CROPS = tuple(NASS_COL)
OPS = ("plnt", "harv", "kill", "hvkl")
_CSV = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tune", "nass_us_yields.csv")


def _trend():
    d = pd.read_csv(_CSV); T = {}
    for c, col in NASS_COL.items():
        x = d[["year", col]].dropna(); b, a = np.polyfit(x.year, x[col], 1)
        T[c] = {k: a + b * v for k, v in MID.items()}
    return T


TREND = _trend()

# SE state trends (2026-12-03, user request after Egli 2008): NASS Quick Stats SURVEY annual state yields 1975-2025
# (tune/nass_state_yields.csv; corn grain, soybeans, upland cotton, peanuts, winter wheat; all practices), linear
# trend per state, decade ratio = mean over GA, AL, MS of each state's T(dec)/T(ref) (peanut: GA, AL - MS series starts
# 2005). Per-crop source (user decision 2026-12-03): SE for cotton, peanut, wheat; US for corn and soybean, whose SE
# state trends are inflated by the shift of SE corn / soybean onto irrigated land (no irrigated-only series to
# separate it; the site schedules carry irrigation explicitly). Env ERAS_SOURCE=us|se forces one source for all crops.
SOURCE_BY_CROP = {"corn": "us", "soyb": "us", "cots": "se", "pnut": "se", "wwht": "se"}
SE_STATES = ("GA", "AL", "MS")
SE_ITEM = {"corn": "CORN", "soyb": "SOYBEANS", "cots": "COTTON", "pnut": "PEANUTS", "wwht": "WWHT"}
_CSV_SE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tune", "nass_state_yields.csv")
HI_MULT_MAX = 1.25   # harv_idx multiplier cap; the excess goes into bm_e (yield product unchanged)


def _trend_se():
    if not os.path.exists(_CSV_SE):
        return {}
    d = pd.read_csv(_CSV_SE); T = {}
    for c, it in SE_ITEM.items():
        T[c] = {}
        for st in SE_STATES:
            x = d[(d.item == it) & (d.state == st)].dropna()
            if len(x) >= 30:
                b, a = np.polyfit(x.year, x.value, 1)
                T[c][st] = {k: a + b * v for k, v in MID.items()}
    return T


TREND_SE = _trend_se()


def ratio(crop, dec, ref, source=None):
    src = source or os.environ.get("ERAS_SOURCE") or SOURCE_BY_CROP[crop]
    if src == "se" and TREND_SE.get(crop):
        return float(np.mean([T[dec] / T[ref] for T in TREND_SE[crop].values()]))
    return TREND[crop][dec] / TREND[crop][ref]


def decade(y):
    return min(DECADES[-1], max(DECADES[0], (int(y) // 10) * 10))


def name(crop, dec):
    return f"{crop}{dec % 100:02d}"


def factors(crop, dec, ref=None):
    """(bm_e multiplier, harv_idx multiplier) for crop in decade dec relative to its reference decade."""
    if os.environ.get("ERAS_UNIT") == "1":   # test hook: era entries identical to the base rows
        return 1.0, 1.0
    r = ratio(crop, dec, ref or REF[crop])
    s = SPLIT[crop]
    fh = min(HI_MULT_MAX, r ** (1 - s))
    return r / fh, fh


def _refs(d):
    ref = dict(REF); p = os.path.join(d, "era_ref.cfg")
    if os.path.exists(p):
        for ln in open(p):
            w = ln.split("#")[0].split()
            if len(w) == 2 and w[0] in ref:
                ref[w[0]] = int(w[1])
    return ref


def _sched_years(d):
    """management.sch: relabel cash-crop ops by decade in place; return {crop: set(decades)}."""
    y0 = int(open(os.path.join(d, "time.sim")).read().split("\n")[2].split()[1])
    p = os.path.join(d, "management.sch"); L = open(p).read().split("\n"); used = {}
    # The era follows the PLANTING year: harv / kill / hvkl use the name the crop was planted under, so a crop
    # planted in 1989 and harvested in 1990 is killed under the name it is growing as (a renamed kill would leave
    # the planted entry alive for the rest of the run).
    k, cur = 0, {}
    for i in range(3, len(L)):
        w = L[i].split()
        if not w:
            continue
        if len(w) == 3 and w[1].isdigit() and w[2].isdigit():   # next schedule block
            k, cur = 0, {}; continue
        if w[0] == "skip":
            k += 1; continue
        if w[0] in OPS and len(w) > 4 and w[4] in CROPS:
            if w[0] == "plnt" or w[4] not in cur:
                cur[w[4]] = decade(y0 + k)
            dec = cur[w[4]]
            if w[0] in ("kill", "hvkl"):
                cur.pop(w[4])
            used.setdefault(w[4], set()).add(dec)
            m = list(re.finditer(r"\S+", L[i]))[4]
            new = name(w[4], dec); width = m.end() - m.start()
            L[i] = L[i][:m.start()] + (new.rjust(width) if len(new) <= width else new) + L[i][m.end():]
        elif w[0] in OPS and len(w) > 4 and w[4][:4] in CROPS and w[4][4:].isdigit():   # already relabelled
            used.setdefault(w[4][:4], set()).add(2000 + int(w[4][4:]) if int(w[4][4:]) < 50 else 1900 + int(w[4][4:]))
    open(p, "w").write("\n".join(L))
    return used


def _plant_ini(d, used):
    p = os.path.join(d, "plant.ini"); L = open(p).read().split("\n"); out = L[:2]; i = 2
    while i < len(L):
        w = L[i].split()
        if len(w) == 3 and w[1].isdigit():
            n = int(w[1]); body = L[i + 1:i + 1 + n]
            have = {b.split()[0] for b in body if b.split()}
            add = [name(c, dec) for c in sorted(used) for dec in sorted(used[c]) if name(c, dec) not in have]
            tmpl = next(b for b in body if b.split())
            new = []
            for nm in add:
                v = tmpl.split(); v[0] = nm; v[2:] = ["0.0"] * (len(v) - 2)
                new.append(f"{'':>54}{nm:<4}{v[1]:>18}" + "".join(f"{float(x):>14.1f}" for x in v[2:]))
            m = list(re.finditer(r"\S+", L[i]))[1]
            out.append(L[i][:m.start()] + str(n + len(add)).rjust(m.end() - m.start()) + L[i][m.end():])
            out += body + new
            i += 1 + n
        else:
            out.append(L[i]); i += 1
    open(p, "w").write("\n".join(out))


def apply_eras(d, S1):
    """Add decade plant entries (from the rows params.apply just set) and relabel the schedule. Rebuilds era rows
    on every call, so a repeated apply() keeps them consistent with the base rows."""
    if not ERAS or os.environ.get("ERAS", "1") == "0":
        return
    ref = _refs(d)
    used = _sched_years(d)
    if not used:
        return
    p = os.path.join(d, "plants.plt"); head, cols, rows = S1.read_table(p)
    jb, jbh, jh = cols.index("bm_e"), cols.index("bm_e_hi"), cols.index("harv_idx")
    rows = [r for r in rows if not (r[0][:4] in CROPS and r[0][4:].isdigit())]
    base = {r[0]: r for r in rows}
    for c in sorted(used):
        for dec in sorted(used[c]):
            fb, fh = factors(c, dec, ref[c]); r = list(base[c]); r[0] = name(c, dec)
            r[jb] = S1.fmt(float(r[jb]) * fb); r[jbh] = S1.fmt(float(r[jbh]) * fb); r[jh] = S1.fmt(float(r[jh]) * fh)
            rows.append(r)
    S1.write_table(p, head, cols, rows)
    _plant_ini(d, used)


def table():
    """bm_e and harv_idx multipliers by crop and decade (global reference decades)."""
    return pd.DataFrame([dict(crop=c, decade=dec, yield_ratio=ratio(c, dec, REF[c]),
                              bm_e_x=factors(c, dec)[0], harv_idx_x=factors(c, dec)[1]) for c in CROPS for dec in DECADES])
