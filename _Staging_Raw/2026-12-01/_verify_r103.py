import io, math

L10 = math.log10
ok = 0
fail = []


def has(path, *tokens):
    s = io.open(path, encoding='utf-8').read()
    miss = [t for t in tokens if t not in s]
    global ok
    if miss:
        fail.append((path.split('\\')[-1], miss))
    else:
        ok += 1


# no26 双区阀位
v1 = 50.0 + 4.0 * (160.0 - 155.0)
v2 = 50.0 + 4.0 * (150.0 - 152.0)
avg = (155.0 + 152.0) / 2.0
has(r'C:\Library\DL_Algo\FB_DL_AsphaltBinderTankCtrl.st',
    '%.4f' % v1, '%.4f' % v2, '%.1f' % avg)

# no28 Saal 黏温窗口
pen, ts, nu_s = 70.0, 49.0, 1.2e8
nu25 = 1.0e12 * 10 ** (-0.014286 * pen)
y25 = L10(L10(nu25 + 0.7))
ys = L10(L10(nu_s + 0.7))
x25 = L10(298.15)
xs = L10(ts + 273.15)
B = (y25 - ys) / (xs - x25)
A = y25 + B * x25


def T(v):
    y = L10(L10(v * 1000.0 + 0.7))
    return 10 ** ((A - y) / B) - 273.15


has(r'C:\Library\DL_Algo\FC_DL_AsphaltMixTempWindowCalc.st',
    '%.4f' % T(0.19), '%.4f' % T(0.15), '%.4f' % T(0.30), '%.4f' % T(0.26))

# no31 氧提取率
res = 98000.0 * 20.95 / 100.0
prod = 18780.0 * 99.6 / 100.0
rec = prod / res * 100.0
waste = (res - prod) / 0.023
ar = 98000.0 * 0.934 / 100.0
has(r'C:\Library\DL_Process\FC_DL_AsuProductYieldCalc.st',
    '%.4f' % res, '%.4f' % prod, '%.6f' % rec, '%.4f' % waste, '%.4f' % ar)

# no32 露点双向
pws = 610.94 * 10 ** (7.5 * (-68.0) / (237.3 - 68.0))
ppm = pws / 101325.0 * 1e6
has(r'C:\Library\DL_Process\FC_DL_AsuTraceImpurityCalc.st',
    '%.6f' % pws, '%.6f' % ppm, '25.000000', '0.250000')

# no33 膨胀机
ratio = 0.26 ** (0.4 / 1.4)
Tis = 300.0 * ratio
his = 1.005 * (300.0 - Tis)
hact = 1.005 * 130.0
eff = his / hact * 100.0
kw = hact * (20000.0 * 1.293 / 3600.0)
has(r'C:\Library\DL_Process\FC_DL_AsuExpanderIsentropicCalc.st',
    '%.6f' % ratio, '%.4f' % Tis, '%.4f' % his, '%.4f' % eff, '%.4f' % kw)

# no34 纯度
has(r'C:\Library\DL_Process\FC_DL_AsuO2PurityCalc.st',
    '4000.0000', '71.2950', '0.1000', '0.9700', '0.9800')

# no36 下塔液位
pv = 2.0 * (45.0 - 50.0)
ff = 0.5 * (35.0 - 25.0) / 10.0
valve = 50.0 + pv - ff
has(r'C:\Library\DL_Process\FB_DL_AsuLowerTowerLevelCtrl.st',
    '%.2f' % valve, '-10.00', '0.50', '5.00')

# no37 跑冷
loss = (25.0 - (-8.0)) / 50.0 * 100.0
has(r'C:\Library\DL_Process\FB_DL_AsuPerliteGuard.st', '%.4f' % loss, '7.5000')

# no38 降温
C = 200000.0 * 0.5
tot = C * 220.0
rate = 125.0 * 3600.0 / C
hrs = 220.0 / rate
has(r'C:\Library\DL_Process\FC_DL_AsuCooldownRateCalc.st',
    '%.1f' % tot, '%.6f' % rate, '%.6f' % hrs, '2.880000', '76.388889')

# no40 冷箱进度
avg40 = (30 + 28 + 20 + 15 + 10 + 5) / 6.0
prog = (35.0 - avg40) / (35.0 + 185.0) * 100.0
has(r'C:\Library\DL_Process\FB_DL_AsuColdBoxCooldownSeq.st',
    '18.0000', '%.6f' % prog)

# no41 盐浆密度
phi = (1290.0 - 1200.0) / (2160.0 - 1200.0)
cm = (1200.0 - 1000.0) / 7.65
sat = cm / 26.28 * 100.0
has(r'C:\Library\DL_Base\FC_DL_SaltCrystMagmaDensityCalc.st',
    '9.3750', '%.4f' % (phi * 2160.0), '%.4f' % cm, '%.4f' % sat)

# no42 粒度分布
s = [0.15, 0.25, 0.4, 0.6, 0.85, 1.18, 1.7, 2.0]
r = [5.0, 10.0, 20.0, 25.0, 20.0, 12.0, 6.0, 2.0]
pas = []
acc = 0.0
for x in r:
    acc += x
    pas.append(acc)


def interp(t):
    for i in range(8):
        if pas[i] >= t:
            if i == 0:
                return s[0]
            f = (t - pas[i - 1]) / (pas[i] - pas[i - 1])
            return s[i - 1] + f * (s[i] - s[i - 1])
    return s[7]


mean = sum(r[i] * s[i] for i in range(8)) / 100.0
var = sum(r[i] * (s[i] - mean) ** 2 for i in range(8)) / 100.0
cv = math.sqrt(var) / mean * 100.0
has(r'C:\Library\DL_Base\FC_DL_SaltCrystUniformityCalc.st',
    '%.4f' % interp(10), '%.4f' % interp(50), '%.4f' % interp(90), '%.4f' % cv)

# no43 介稳区
cs = 26.28 + 0.181 * (60.0 - 25.0)
S = 34.0 / cs
dT = (34.0 - cs) / 0.181
base = 15.0 * math.sqrt(2.0)
mszw = base * 0.97
idx = dT / mszw
has(r'C:\Library\DL_Base\FC_DL_SaltCrystMetastableWidthCalc.st',
    '%.6f' % S, '%.6f' % dT, '%.6f' % base, '%.6f' % mszw, '%.6f' % idx)

# no44 富集度
has(r'C:\Library\DL_Base\FB_DL_SaltCrystMotherLiquorGuard.st',
    '1.2000', '0.7000', '60.0', '0.7000')

print('PASS_GROUPS', ok)
print('FAIL', len(fail))
for f in fail:
    print(f)
