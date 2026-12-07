import math
L10 = math.log10

print("=== no33 ===")
pIn, TIn, pOut, TOut, flow = 5.0, 300.0, 1.3, 170.0, 20000.0
k, cp, rho = 1.4, 1.005, 1.293
r = pOut / pIn
e = (k - 1.0) / k
ratio = r ** e
Tis = TIn * ratio
his = cp * (TIn - Tis)
hact = cp * (TIn - TOut)
eff = his / hact * 100.0
m = flow * rho / 3600.0
kw = hact * m
print("r=%.4f e=%.6f ratio=%.6f Tis=%.4f his=%.4f hact=%.4f eff=%.4f m=%.6f kW=%.4f" % (r, e, ratio, Tis, his, hact, eff, m, kw))

print("=== no34 ===")
pur, crude, rec, waste = 99.60, 3.0, 75.0, 200.0
imp = (100.0 - pur) * 10000.0
fac1 = 1.0 - crude / 100.0
fac2 = 1.0 - (waste / 1.0e6) * 100.0
ay = rec * fac1 * fac2
print("imp=%.1f fac1=%.6f fac2=%.6f arYield=%.6f margin=%.4f" % (imp, fac1, fac2, ay, pur - 99.5))

print("=== no38 ===")
m2, cp2, ts, tt, qr, ql = 200000.0, 0.5, 35.0, -185.0, 200.0, 75.0
C = m2 * cp2
tot = C * (ts - tt)
net = qr - ql
rate = net * 3600.0 / C
hh = (ts - tt) / rate
print("C=%.1f total=%.1f net=%.4f rate=%.6f h=%.6f" % (C, tot, net, rate, hh))

print("=== no41 ===")
rm, T, rl, rc = 1290.0, 25.0, 1200.0, 2160.0
phi = (rm - rl) / (rc - rl)
gl = phi * rc
cm = (rl - 1000.0) / 7.65
cs = 26.28 + 0.181 * (T - 25.0)
sat = cm / cs * 100.0
print("phi=%.6f volPct=%.6f GL=%.6f cm=%.6f cs=%.6f sat=%.6f" % (phi, phi * 100, gl, cm, cs, sat))

print("=== no42 ===")
s = [0.15, 0.25, 0.4, 0.6, 0.85, 1.18, 1.7, 2.0]
r2 = [5.0, 10.0, 20.0, 25.0, 20.0, 12.0, 6.0, 2.0]
n = 8
pas = [sum(r2[i:]) for i in range(n)]
print("passing", pas)


def interp(target):
    for i in range(n):
        if pas[i] <= target:
            if i == 0:
                return s[0]
            p0, p1 = pas[i - 1], pas[i]
            f = (p0 - target) / (p0 - p1) if p0 != p1 else 0.0
            return s[i - 1] + f * (s[i] - s[i - 1])
    return s[n - 1]


for tgt in (90, 50, 10):
    print("D%d = %.6f" % (tgt, interp(tgt)))
mean = sum(r2[i] * s[i] for i in range(n)) / 100.0
var = sum(r2[i] * (s[i] - mean) ** 2 for i in range(n)) / 100.0
sd = var ** 0.5
print("mean=%.6f var=%.6f sd=%.6f cv=%.6f" % (mean, var, sd, sd / mean * 100))

print("=== no43 ===")
Tc, C2, cool, seed = 60.0, 34.0, 2.0, 3.0
cs3 = 26.28 + 0.181 * (Tc - 25.0)
S = C2 / cs3
dT = (C2 - cs3) / 0.181
base = 15.0 * (cool ** 0.5)
mszw = base * (1.0 - seed / 100.0)
idx = dT / mszw
print("cs=%.6f S=%.6f dT=%.6f base=%.6f mszw=%.6f idx=%.6f" % (cs3, S, dT, base, mszw, idx))

print("=== no26 ===")
sp = [160.0, 150.0]
act = [155.0, 152.0]
kp = 4.0
for i in range(2):
    e2 = sp[i] - act[i]
    v = 50.0 + kp * e2
    print(" zone%d err=%.4f valve=%.4f" % (i + 1, e2, v))
print("avg=%.4f" % ((act[0] + act[1]) / 2.0))

print("=== no36 ===")
sp36, act36, dp = 50.0, 45.0, 25.0
kp36 = 2.0
err = sp36 - act36
v = 50.0 + kp36 * err - 0.5 * (dp - 25.0) / 10.0
print("err=%.4f valve=%.4f" % (err, v))

print("=== no37 ===")
amb = 25.0
skin = [18.0, 12.0, 5.0, -3.0, -8.0, 2.0, 14.0, 20.0]
mn = min(skin)
idxm = skin.index(mn) + 1
loss = (amb - mn) / 50.0 * 100.0
print("min=%.4f idx=%d loss=%.6f" % (mn, idxm, loss))
