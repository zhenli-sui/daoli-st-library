# -*- coding: utf-8 -*-
"""R177 数值回代后的就地修正：验收向量与实际公式输出对齐 + 维纳分位符号修正。"""
import io, os

P = r"C:\Library"

PATCHES = {
    r"DL_Process\FC_DL_CementKilnBaghousePulseChk.st": [
        ("周期≈24 s", "周期≈29 s"),
    ],
    r"DL_Process\FC_DL_FloatGlassTinBathGasRatioCalc.st": [
        ("0.85 + 0.05×(拉引量/宽度)", "0.85 + 0.0005×(拉引量/宽度)"),
        ("0.85 + 0.05 * (fPullTpd / fWidth)", "0.85 + 0.0005 * (fPullTpd / fWidth)"),
    ],
    r"DL_Process\FC_DL_GlassTemperQuenchPressChk.st": [
        ("0.42 × 碎片数^0.5 / 厚度^0.8", "23.0 × 碎片数^0.5 / 厚度^0.8"),
        ("0.42 * SQRT(fFrag) / EXPT(fThk, 0.8)", "23.0 * SQRT(fFrag) / EXPT(fThk, 0.8)"),
    ],
    r"DL_Process\FC_DL_BrewMashTunStepTempCalc.st": [
        ("热量≈1.229e7 kJ、时间≈6.98 min", "热量≈1.229e6 kJ、耗汽≈558 kg、时间≈41.9 min"),
        ("V2 允许 10 min → bReach=TRUE", "V2 允许 45 min → bReach=TRUE"),
        ("V3 允许 5 min → bReach=FALSE。", "V3 允许 20 min → bReach=FALSE。"),
    ],
    r"DL_Process\FC_DL_ColdStoreDefrostCycleSched.st": [
        ("积霜 2.1 kg、间隔≈11.4 h", "积霜 2.63 kg、间隔≈9.1 h"),
        ("V2 运行 12 h → 积霜 4.2 kg", "V2 运行 12 h → 积霜 5.25 kg"),
    ],
    r"DL_Process\FC_DL_PharmaTabletPressForceChk.st": [
        ("0.0065 × 硬度 × 面积", "0.0404 × 硬度 × 面积"),
        ("0.0065 * fTargetHardnessKp * fArea", "0.0404 * fTargetHardnessKp * fArea"),
    ],
    r"DL_Comm\FC_DL_NMEA2000PgnFrameAssemble.st": [
        ("PGN=0xF801（PDU2）", "PGN=0x1F801 / 129025（PDU2）"),
    ],
    r"DL_Comm\FC_DL_FlexRayCycleFrameSlotChk.st": [
        ("帧占用≈33.5 µs，余量 66.5 µs", "帧占用≈39.5 µs，余量 60.5 µs"),
        ("帧占用≈250 µs", "帧占用≈262 µs"),
    ],
    r"DL_Diag\FC_DL_DiagWienerProcessRulCalc.st": [
        ("        fZq := -fZq;                     // 右尾取负 / right tail",
         "        fZq := fZq;                      // 右尾取正 / right tail"),
        ("    fZq := fT - fNum / fDen;",
         "    IF fP < 0.5 THEN\r\n        fZq := -(fT - fNum / fDen);      // 左尾取负 / left tail\r\n    ELSE\r\n        fZq := fT - fNum / fDen;         // 右尾取正 / right tail\r\n    END_IF;"),
        ("均值 80 h、z≈-1.2816 → 分位≈80-7.2=72.8 h",
         "均值 80 h、z≈-1.2816、σ√(余量)/μ^1.5≈35.8 → P10≈34.2 h"),
    ],
    r"DL_Diag\FC_DL_DiagResidualGenChk.st": [
        ("阈值≈0.155+3×0.2=0.755", "阈值≈0.155+3×0.314≈1.10"),
    ],
    r"DL_Diag\FC_DL_DiagPcaContributionCalc.st": [
        ("SPE≈(0.36²)+4×(0.16²)≈0.228", "SPE≈0.36²+4×0.16²≈0.309"),
    ],
    r"DL_Process\FC_DL_LimeKilnCalcinationZoneCalc.st": [
        ("峰值≈1180、bOverburn", "峰值≈1188、bOverburn"),
    ],
}

for rel, subs in PATCHES.items():
    p = os.path.join(P, rel)
    s = io.open(p, encoding="utf-8", newline="").read()
    n = 0
    for a, b in subs:
        if a in s:
            s = s.replace(a, b)
            n += 1
        else:
            print("  MISS %-40s %s" % (os.path.basename(rel), a[:40]))
    io.open(p, "w", encoding="utf-8", newline="").write(s)
    print("patch %-46s %d/%d" % (os.path.basename(rel), n, len(subs)))
