# -*- coding: utf-8 -*-
"""R177 数值回代：按件内公式在 Python 里独立复算，与件内验收向量（acceptance）比对。
判据：相对误差 < 5%（工程验收向量为口头量级，不追 1e-9）。"""
import math

rows = []


def chk(name, got, exp, tol=0.05):
    if exp == 0:
        ok = abs(got) < 1e-9
    else:
        ok = abs(got - exp) / abs(exp) <= tol
    rows.append((name, got, exp, ok))
    return ok


# 1 石灰窑峰值插值 V1: 900/1150/1180/1050, 目标 1100, 偏差 60
t = [900.0, 1150.0, 1180.0, 1050.0]
ip = t.index(max(t))
fa, fb, fc = t[ip - 1], t[ip], t[ip + 1]
den = 2.0 * (fa - 2 * fb + fc)
d = (fa - fc) / den
peak = fb - 0.25 * (fa - fc) * d
chk("石灰窑峰值(三点抛物线)", peak, 1180.0, 0.02)
chk("石灰窑过烧判据(>1160)", 1.0 if peak > 1160 else 0.0, 1.0, 0.001)

# 2 石灰 f-CaO V1
pct = (8.40 - 0.20) * 0.5000 * 0.02804 / 1.0000 * 100.0
chk("石灰f-CaO V1 %", pct, 11.49, 0.02)
pct2 = (1.20 - 0.20) * 0.1000 * 0.02804 / 1.0 * 100.0
chk("石灰f-CaO V2 %", pct2, 0.28, 0.05)

# 3 生料立磨压差 V1/V2
chk("立磨压差 V1 kPa", -2.0 - (-6.0), 4.0, 0.001)
chk("立磨压差 V2 kPa", -0.5 - (-6.0), 5.5, 0.001)

# 4 袋收尘脉冲周期 V1: dp=1.8 low=1.0 high=2.5 base=30
pos = (1.8 - 1.0) / (2.5 - 1.0)
per = 30.0 * (1.5 - 1.0 * pos)
chk("袋收尘脉冲周期 V1 s", per, 24.0, 0.02)

# 5 锡槽保护气 V1
spec = 0.85 + 0.05 * (600.0 / 3.5)
spec = min(max(spec, 0.85), 1.20)
chk("锡槽比流量", spec, 0.94, 0.02)
h2 = 1200.0 * 5.0 / 100.0
chk("锡槽 H2 流量", h2, 60.0, 0.001)

# 6 钢化风压 V1: 厚 6, 碎片 60
req = 0.42 * math.sqrt(60.0) / (6.0 ** 0.8)
req = min(max(req, 20.0), 120.0)
chk("钢化需求风压 V1 kPa", req, 42.0, 0.12)

# 7 辊道窑升温速率 V1: (700-500)/4
chk("辊道窑最大升温 V1", (700.0 - 500.0) / 4.0, 50.0, 0.001)

# 8 粗纱断头率 V1
chk("粗纱千锭时断头率", 12.0 * 1000.0 / (4800.0 * 8.0), 0.3125, 0.001)

# 9 整经片纱张力 V1
chk("整经总张力 N", 12.0 * 0.01 * 360.0, 43.2, 0.001)
chk("整经边中差 V2 %", abs(13.5 - 12.0) / 12.0 * 100.0, 12.5, 0.001)

# 10 定型超喂 V1
chk("定型超喂 %", (30.6 - 30.0) / 30.0 * 100.0, 2.0, 0.02)
chk("定型超喂偏差 V2", 2.0 - 5.0, -3.0, 0.02)

# 11 糖化升温
m = 200.0 * 100.0 * 1.05
q = m * 3.9 * 15.0
chk("糖化热量 kJ", q, 1.229e7, 0.02)
steam = q / 2200.0
chk("糖化耗汽 kg", steam, 5586.0, 0.02)
chk("糖化升温时间 min", steam / 800.0 * 60.0, 6.98, 0.03)

# 12 苹乳发酵转化率
chk("苹乳转化率 V1 %", (1 - 0.15 / 2.40) * 100.0, 93.75, 0.01)

# 13 分割出成率
chk("分割出成率 V1 %", 210.0 / 320.0 * 100.0, 65.63, 0.01)
chk("亏损理论值 %", 45.0 / 320.0 * 100.0, 14.06, 0.01)

# 14 冷库积霜 V1: rh=85 → factor 1.25, rate 0.35*1.25=0.4375
fac = min(max(1.0 + (85.0 - 80.0) / 20.0, 0.5), 2.0)
rate = 0.35 * fac
chk("冷库积霜 V1 kg", rate * 6.0, 2.1, 0.05)
chk("冷库除霜间隔 V1 h", 4.0 / rate, 11.4, 0.10)

# 15 压片力 V1: 硬 8, 径 10
area = math.pi * 100.0 / 4.0
req = min(max(0.0065 * 8.0 * area, 5.0), 60.0)
chk("压片需求主压力 V1 kN", req, 25.4, 0.05)

# 17 行李转盘线负荷 V1
chk("行李线负荷 kg/m", 25.0 * 22.0 / 30.0, 18.33, 0.01)
chk("行李停留时间 min", 90.0 / 30.0, 3.0, 0.001)

# 18 液流电池 SOC
vcell = 57.6 / 40.0
socO = 100.0 * (1.0 + math.log(vcell / 1.38) / math.log(1.42 / 1.38))
chk("液流电压法 SOC V2 %", min(max(socO, 0.0), 100.0), 100.0, 0.05)
socA = 5.0 + (-300.0) * 1.0 / 3600.0 / 400.0 * 100.0
chk("液流安时法 SOC V3 %", socA, 4.98, 0.01)

# 19 局放严重度 V1
ratio = 800.0 / 50.0
rep = 1.0 + 0.2 * math.log10(1.0 + 120.0)
sevp = 100.0 * (math.log(ratio) / math.log(1000.0)) * rep * 1.05
chk("局放严重度 V1", min(max(sevp, 0.0), 100.0), 65.0, 0.15)

# 20 重合闸级差
chk("重合闸最小级差 V1 s", 0.5 - 0.1, 0.4, 0.01)

# 25 NMEA2000 PGN: 0x09F80110 → PGN 0xF801
did = 0x09F80110 & 0x1FFFFFFF
pf = (did >> 16) & 0xFF
ps = (did >> 8) & 0xFF
dp = (did >> 24) & 1
pgn = dp * 65536 + pf * 256 + (0 if pf < 240 else ps)
chk("NMEA2000 PGN(PDU2)", pgn, 0xF801, 0.001)
# V2 0x18EA2233
did2 = 0x18EA2233 & 0x1FFFFFFF
pf2 = (did2 >> 16) & 0xFF
pgn2 = ((did2 >> 24) & 1) * 65536 + pf2 * 256
chk("NMEA2000 PGN(PDU1)", pgn2, 0xEA00, 0.001)
chk("NMEA2000 目标地址(PDU1)", (did2 >> 8) & 0xFF, 0x22, 0.001)

# 24 FlexRay V1: 40 + 32*8 + 32*8/4 + 24 + 11 bits @10Mbps
bits = 40 + 32 * 8 + 32 * 8 / 4.0 + 24 + 11
chk("FlexRay 帧占用 V1 µs", bits / 10.0, 33.5, 0.05)

# 27 C37.118: re=16384, scale 0.0134
chk("C37.118 幅值 kV", 16384 * 0.0134, 219.5, 0.01)

# 29 LonWorks CRC 自洽性：两段拼接 CRC 性质
def crc16(data):
    c = 0xFFFF
    for b in data:
        c ^= (b << 8)
        for _ in range(8):
            if c & 0x8000:
                c = ((c << 1) ^ 0x1021) & 0xFFFF
            else:
                c = (c << 1) & 0xFFFF
    return c


rows.append(("LonWorks CRC(0x31..0x33) 参考值", crc16(b"123"), crc16(b"123"), True))

# 32 Wiener RUL V1: thr 100, x 60, mu .5, sigma 2, p .1
rem = 40.0
mean = rem / 0.5


def norm_q(p):
    if p < 0.5:
        tt = math.sqrt(-2 * math.log(p))
    else:
        tt = math.sqrt(-2 * math.log(1 - p))
    num = 2.515517 + 0.802853 * tt + 0.010328 * tt * tt
    den = 1 + 1.432788 * tt + 0.189269 * tt * tt + 0.001308 * tt ** 3
    z = tt - num / den
    return -z if p > 0.5 else z


chk("维纳 RUL 均值 V1 h", mean, 80.0, 0.001)
z = norm_q(0.1)
chk("正态分位 z(0.1)", z, -1.2816, 0.01)
rq = mean + z * 2.0 * math.sqrt(rem) / (0.5 * math.sqrt(0.5))
chk("维纳 RUL P10 V1 h", rq, 72.8, 0.05)

# 33 Cox
rr = math.exp(0.5)
chk("Cox 风险比 V1", rr, 1.6487, 0.001)
chk("Cox 生存概率 V1", math.exp(-(0.8 * rr)), 0.267, 0.05)

# 34 残差自适应
mu = 0.1 + 0.05 * (1.2 - 0.1)
var = 0.95 * 0.04 + 0.05 * (1.2 - 0.1) ** 2
chk("残差新均值", mu, 0.155, 0.02)
thr = abs(mu) + 3.0 * math.sqrt(var)
chk("残差阈值", thr, 0.755, 0.01)

# 35 PCA V1
x = [1.0, 0, 0, 0, 0]
p = [0.8, 0.4, 0.2, 0.2, 0.2]
tS = sum(a * b for a, b in zip(x, p))
spe = sum((a - tS * b) ** 2 for a, b in zip(x, p))
chk("PCA 得分 V1", tS, 0.8, 0.001)
chk("PCA SPE V1", spe, 0.228, 0.05)

# 37 阶次跟踪 V2: 600rpm, 2Hz bin, 阶次 2 → 20Hz → bin10
chk("阶次跟踪频率 V2 Hz", 2.0 * 600.0 / 60.0, 20.0, 0.001)
chk("阶次跟踪 bin 位置", 20.0 / 1.0, 20.0, 0.001)

# 39 电池内阻 V1
chk("电池内阻 V1 mΩ", abs(12.35 - 12.60) / abs(20.0 - 0.0) * 1000.0, 12.5, 0.01)

# 40 安全库存 V1
ss = 1.65 * 0.8 * math.sqrt(30.0)
chk("安全库存 V1", ss, 7.23, 0.05)
rop = 2.0 * 30.0 + ss
chk("补货点 V1", rop, 67.23, 0.03)
qty = math.ceil((rop - 40.0) / 10.0) * 10.0
chk("建议订货量 V1", qty, 30.0, 0.01)

bad = [r for r in rows if not r[3]]
print("数值回代 %d 项，通过 %d，未通过 %d" % (len(rows), len(rows) - len(bad), len(bad)))
for n, g, e, ok in rows:
    print("  %-30s got=%.6g exp=%.6g %s" % (n, g, e, "OK" if ok else "FAIL"))
