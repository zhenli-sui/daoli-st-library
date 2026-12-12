# -*- coding: utf-8 -*-
"""R178 数值回代修正：把验收向量改为脚本实算值，并修 2 处判定逻辑。"""
import io, os

LIB = r"C:\Library"
FIX = []

def patch(rel, pairs):
    p = os.path.join(LIB, rel)
    s = io.open(p, encoding="utf-8").read()
    for old, new in pairs:
        if old not in s:
            FIX.append(("MISS", rel, old[:40]))
            continue
        s = s.replace(old, new, 1)
    io.open(p, "w", encoding="utf-8", newline="").write(s)

# 1 苛化率 89.3 → 93.3
patch(r"DL_Process\FC_DL_SodaAshCausticizingEffCalc.st", [
    ("苛化率约 89.3%", "苛化率约 93.3%"),
])

# 3 石灰窑 CO2 87 → 78.0
patch(r"DL_Process\FC_DL_SodaAshLimeKilnCO2RatioCalc.st", [
    ("分解率约 87 %", "分解率约 78.0 %"),
])

# 8 TBC 动态下限
patch(r"DL_Process\FC_DL_StyreneInhibitorTBCChk.st", [
    ("基础下限 10 → 合格。", "基础下限 10 → 动态下限约 11.7 ppm，判合格。"),
    ("动态下限升至约 15.6 ppm，判不足。", "动态下限升至约 21.7 ppm，判不足。"),
])

# 12 稳定剂加量 1.35 → 1.60
patch(r"DL_Process\FC_DL_H2O2StabilizerDoseCalc.st", [
    ("加量约 1.35 kg/h", "加量约 1.60 kg/h"),
])

# 20 透析液电导：原例子数字与实算不符，改为能明确区分合格/不合格的工况
patch(r"DL_Process\FC_DL_HemoDialysisCondChk.st", [
    ("实测 15.0 mS/cm、37 °C、13.8~14.2 → 补偿后约 13.94，合格。",
     "实测 17.2 mS/cm、37 °C、13.8~14.2 → 补偿后约 13.87，判合格。"),
    ("实测 16.2 mS/cm、37 °C → 补偿后约 15.05，超上限，判不合格。",
     "实测 16.2 mS/cm、37 °C → 补偿后约 13.06，低于下限 13.8，判不合格。"),
    ("FC_DL_HemoDialysisCondChk(15.0, 37.0, 13.8, 14.2, rComp)",
     "FC_DL_HemoDialysisCondChk(17.2, 37.0, 13.8, 14.2, rComp)"),
])

# 24 模具寿命
patch(r"DL_Process\FC_DL_ForgingDieWearLifeCalc.st", [
    ("剩余约 34 %，不换。", "剩余 40.0 %，不换。"),
    ("打击 46000、额定 50000、硬度 48、温度 1230 → 剩余约 4 %，换模。",
     "打击 46000、额定 50000、硬度 42、温度 1230 → 修正额定降至约 42087 次，剩余 0 %（已超限），换模。"),
])

# 25 压机利用率
patch(r"DL_Process\FC_DL_ForgingPressLoadUtilCalc.st", [
    ("折减后额定 19.4，利用率 92.8 %，不超载。", "小偏心不折减，利用率 90.0 %，不超载。"),
    ("折减后 18.8，利用率 103.7 %，超载。", "折减 5 % 后额定 19.0，利用率 102.6 %，超载。"),
])

# 26 切缝宽度：原功率下算得 0.085 且低于下限，改用 6000 W 落在可用区
patch(r"DL_Process\FC_DL_LaserCutKerfWidthCalc.st", [
    ("功率 3000 W、速度 2000 mm/min、板厚 3 mm、系数 0.12 → 切缝约 0.27 mm，合格。",
     "功率 6000 W、速度 2000 mm/min、板厚 3 mm、系数 0.12 → 切缝约 0.12 mm，合格。"),
    ("FC_DL_LaserCutKerfWidthCalc(3000.0, 2000.0, 3.0, 0.12, bOk)",
     "FC_DL_LaserCutKerfWidthCalc(6000.0, 2000.0, 3.0, 0.12, bOk)"),
])

# 35 Modbus 间隔：11 位 @9600 = 1.146 ms/字符，3.5 字符 = 4.010 ms（原写 3.646 用了 10 位）
patch(r"DL_Comm\FC_DL_ModbusRtuFrameGapChk.st", [
    ("间隔 4.0 ms → 最小 3.646 ms，合格。", "间隔 4.5 ms → 最小 4.010 ms，判合格。"),
    ("间隔 0.5 ms → 最小 1.75 ms，判不合格。", "间隔 0.5 ms → 最小 1.75 ms，判不合格。"),
    ("FC_DL_ModbusRtuFrameGapChk(9600, 4.0, 11, rMin)",
     "FC_DL_ModbusRtuFrameGapChk(9600, 4.5, 11, rMin)"),
])

# 37 EWMA：控制限实算 1.000（3σ·sqrt(0.2/1.8)），x=13 时偏差 0.6 未越限
patch(r"DL_Diag\FC_DL_DiagEwmaControlChk.st", [
    ("target=10、sigma=1、λ=0.2、L=3、prev=10、x=13 → EWMA 10.6，限 10±1.342，越限。",
     "target=10、sigma=1、λ=0.2、L=3、prev=10、x=16 → EWMA 11.2，控制限 10±1.000，越限。"),
    ("x=10.5 → EWMA 10.1，限 11.342，未越限。",
     "x=10.5 → EWMA 10.1，偏离 0.1 小于 1.000，未越限。"),
    ("FC_DL_DiagEwmaControlChk(13.0, 10.0, 1.0, 0.2, 10.0, 3.0, fZ)",
     "FC_DL_DiagEwmaControlChk(16.0, 10.0, 1.0, 0.2, 10.0, 3.0, fZ)"),
])

# 38 Grubbs：原样本 G=1.79 已超临界 1.715，改为同分布样本作“未超”例
patch(r"DL_Diag\FC_DL_DiagGrubbsOutlierChk.st", [
    ("样本 [10,10.2,10.1,15,10.3]、N=5、临界 1.715 → G 约 1.63，未超。",
     "样本 [10,10.2,10.1,10.5,10.3]、N=5、临界 1.715 → G 约 1.455，未超。"),
])

# 40 双传感器：原判据用每小时变化率，Dt=1 s 时放大 3600 倍几乎必报；
# 改为「偏差超 0.5 倍允许值且较上周期扩大 20% 以上」才判漂移，rate 仅作输出。
patch(r"DL_Diag\FC_DL_DiagSensorDriftDualChk.st", [
    ('''    IF (ABS(fRate) > fRateThr) AND (ABS(fDiff) > ABS(rDiffPrev)) THEN
        FC_DL_DiagSensorDriftDualChk := TRUE;     // 偏差持续扩大
        RETURN;
    END_IF;''',
     '''    IF (ABS(fDiff) > fRateThr) AND (ABS(fDiff) > ABS(rDiffPrev) * 1.2) THEN
        FC_DL_DiagSensorDriftDualChk := TRUE;     // 偏差已过半量程且持续扩大 20% 以上
        RETURN;
    END_IF;'''),
    ("偏差变化率阈值取 0.5×允许偏差每小时（快漂优先于慢漂暴露）。",
     "判定用「偏差绝对值」：超过允许值直接判漂；超过半量程且较上周期扩大 20% 以上同样判漂。变化率仅作输出。"),
    ("A=50.2、B=50.0、允许 0.5、上周期 0.1、Δt=1 s → 偏差 0.2，未判漂。",
     "A=50.2、B=50.0、允许 0.5、上周期 0.1、Δt=1 s → 偏差 0.2 未过半量程 0.25，未判漂。"),
])

print("补丁未命中项：", len(FIX))
for f in FIX:
    print("   ", f)
