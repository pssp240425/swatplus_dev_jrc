"""Compare two whitespace tables token by token: numbers by relative difference, text exactly.
Exit 1 if the max relative difference exceeds TOL (default 1e-3) or text/shape differs."""
import os, sys
a, b, label = sys.argv[1], sys.argv[2], sys.argv[3]
tol = float(os.environ.get("TOL", "1e-3"))
A, B = open(a).read().split("\n"), open(b).read().split("\n")
if len(A) != len(B): print(f"{label}: line count {len(A)} vs {len(B)}"); sys.exit(1)
mx, where = 0.0, None
for i, (x, y) in enumerate(zip(A, B)):
    X, Y = x.split(), y.split()
    if len(X) != len(Y): print(f"{label}: line {i+2} token count differs"); sys.exit(1)
    for p, q in zip(X, Y):
        try: fp, fq = float(p), float(q)
        except ValueError:
            if p != q: print(f"{label}: line {i+2} text '{p}' vs '{q}'"); sys.exit(1)
            continue
        r = abs(fp - fq) / max(abs(fp), abs(fq), 1e-6)
        if r > mx: mx, where = r, i + 2
print(f"{label}: max relative difference {mx:.2e} (line {where})")
sys.exit(1 if mx > tol else 0)
