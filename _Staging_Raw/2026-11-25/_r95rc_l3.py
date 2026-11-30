# -*- coding: utf-8 -*-
"""R95 返修复裁 L3 数值回代（只读脚本；dl_gate.py 无 --numeric，本轮 L3 由本脚本代值回验，
不计入机器闸通过率）。逐条按 ST 表达式复算，核量纲与量级。"""
import math


def chk(name, got, want, tol, unit, note=""):
    ok = abs(got - want) <= tol * max(1.0, abs(want))
    print("%-4s %-34s 实算=%-14.6g 期望=%-12.6g 单位=%-10s %s"
          % ("OK" if ok else "FAIL", name, got, want, unit, note))
    return ok


res = []

# 1 BlankMask：n=3 → SHL(BYTE#01,3)-1 = 7；uDigitMask=16#0F → 掩码 7
n, mask = 3, 0x0F
low = (1 << n) - 1
res.append(chk("BlankMask 低位全1(n=3)", low & mask, 7, 1e-12, "[-]", "位图与掩码求交"))
# 2 GlyphFont：0x5B → slot 2；0x71 → slot 15
tab = [0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F, 0x77, 0x7C, 0x39, 0x5E, 0x79, 0x71]
res.append(chk("GlyphFont 槽号(0x5B)", tab.index(0x5B), 2, 1e-12, "槽"))
res.append(chk("GlyphFont 槽号(0x71)", tab.index(0x71), 15, 1e-12, "槽"))
# 3 MultiplexSeq 时序：tScan=10ms / 4 位
scan, cnt = 10, 4
slot = max(1, scan // cnt)
blank = 1   # bFastMode = TRUE
if blank >= slot:
    blank = slot // 2
res.append(chk("Multiplex 每槽时长", slot, 2, 1e-12, "ms", "A1 判据 2ms"))
res.append(chk("Multiplex 消隐时长", blank, 1, 1e-12, "ms", "A1 判据 1ms"))
res.append(chk("Multiplex 选位保持", slot - blank, 1, 1e-12, "ms"))
res.append(chk("Multiplex 帧看门狗", scan * 2, 20, 1e-12, "ms", "2 x 一帧"))
# 4 MinusFlag 极性归一：共阴 '1'=0x06 加负号 g=0x40 → 0x46；共阳 0xF9 → 0xB9（bit6=0 即亮）
base_cc, want = 0x06, 0x40
out_cc = base_cc | want
ca_in = base_cc ^ 0xFF
ca_out = (ca_in ^ 0xFF | want) ^ 0xFF
res.append(chk("MinusFlag 共阴叠加", out_cc, 0x46, 1e-12, "[-]"))
res.append(chk("MinusFlag 共阳 g 位(0=亮)", (ca_out >> 6) & 1, 0, 1e-12, "bit", "共阳下不灭段"))
# 5 AnalyzerTwopoint 斜率
res.append(chk("Analyzer 斜率", (-178.5 - (-1.0)) / (7.00 - 4.00), -59.1667, 1e-4, "mV/pH"))
# 6 OrpRef
res.append(chk("OrpRef 修正量", 199.0 + 0.20 * (25 - 25), 199.0, 1e-9, "mV"))
res.append(chk("OrpRef 偏移", 199.0 - 199.0, 0.0, 1e-9, "mV"))
# 7 Turbidity
res.append(chk("Turbidity NTU", 2.0 * ((800 - 0) / (400 - 0)) + 0.2, 4.2, 1e-9, "NTU"))
# 8 Chlorine
res.append(chk("Chlorine 低档 C", (2.00 / 1.00) * (0.40 - 0.02), 0.76, 1e-9, "mg/L"))
res.append(chk("Chlorine 高档 C", (5.00 / 1.00) * (0.40 - 0.02), 1.90, 1e-9, "mg/L"))
# 9 Kcell
k = 1413 * 1e-6 * 100
res.append(chk("Kcell 未修正", k, 0.1413, 1e-6, "1/cm"))
res.append(chk("Kcell 温补后", k / (1 + 0.02 * (35 - 25)), 0.11775, 1e-4, "1/cm"))
# 10 ArcCenter：P1(0,0) P2(10,0) R=6 bCcw
cx, cy = 10 - 0, 0 - 0
ln = math.hypot(cx, cy)
half = ln / 2
h = math.sqrt(max(0.0, 6 * 6 - half * half))
dx = cx / 2 + h * (0 - cy) / ln
dy = cy / 2 + h * cx / ln
res.append(chk("ArcCenter 垂距 h", h, math.sqrt(11), 1e-9, "mm"))
res.append(chk("ArcCenter dx", dx, 5.0, 1e-9, "mm"))
res.append(chk("ArcCenter dy", dy, math.sqrt(11), 1e-9, "mm", "= 3.3166"))
# 11 CornerRounding：θ=90 segA=segB=100 feed=5000 j=50000
r = min((100 / 2) * math.tan(math.radians(90) / 2), 20.0)
vuse = (50000 * r * r) ** (1 / 3)
feed = min(5000.0, vuse * 60)
vact = feed / 60
ratio = vact ** 3 / (r * r * 50000)
res.append(chk("Corner 半径 r", r, 20.0, 1e-9, "mm"))
res.append(chk("Corner jerk 限速", vuse * 60, 16287.0, 3e-3, "mm/min"))
res.append(chk("Corner 采用进给", feed, 5000.0, 1e-9, "mm/min"))
res.append(chk("Corner jerk 使用率", ratio, 0.0289, 5e-2, "[-]", "修前恒 1.000000"))
# 12 Bisect 单步
a, b, fa, fb = 0.0, 2.0, -1.0, 3.0
mid = a + (b - a) / 2
res.append(chk("Bisect 新下界(递增,fa<0)", mid, 1.0, 1e-12, "[-]"))
# 13 Secant 单步
x0, x1, f0, f1 = 1.0, 2.0, -1.0, 3.0
den = f1 - f0
xn = x1 - f1 * (x1 - x0) / den
res.append(chk("Secant 新点", xn, 1.25, 1e-12, "[-]"))
res.append(chk("Secant 位移", xn - x1, -0.75, 1e-12, "[-]"))
# 14 Illinois 折半
fa_, fb_, xp, lastside = -1.0, 3.0, 0.5, 1
midi = min(0.0, 2.0) + abs(2.0 - 0.0) / 2
side = 1 if xp <= midi else 2
fbout = fb_ / 2 if (lastside == side and side == 1) else fb_
res.append(chk("Illinois 侧码", side, 1, 1e-12, "[-]"))
res.append(chk("Illinois 停滞端折半", fbout, 1.5, 1e-12, "[-]"))
# 15 IterSolver：x^2-2 在 [1,2] 上二分，nIterMax=100 / tTimeout=5s 不应触发上限或超时
lo, hi = 1.0, 2.0
n = 0
while abs(hi - lo) > 1e-9 and n < 100:
    m = lo + (hi - lo) / 2
    if m * m - 2.0 < 0:
        lo = m
    else:
        hi = m
    n += 1
res.append(chk("IterSolver 迭代次数", n, 30, 1e-9, "次", "远小于 nIterMax=100"))
res.append(chk("IterSolver 根", (lo + hi) / 2, math.sqrt(2), 1e-8, "[-]"))
# 16 RtcpFiveAxis 的 Z 投影：L=300mm、A=30°、B=0°
res.append(chk("RtcpFiveAxis Z 补偿",
               300.0 * (math.cos(math.radians(30)) * math.cos(math.radians(0)) - 1.0),
               -40.19, 1e-3, "mm", "= L(cosA·cosB − 1)"))
print("\nL3 代值回验：%d/%d 一致" % (sum(res), len(res)))
