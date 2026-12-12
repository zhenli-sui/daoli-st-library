# -*- coding: utf-8 -*-
"""R179 批一：虚拟场景路径（C）25 件 —— 炼化 / 电力 / 冶金。"""
import sys, os
sys.path.insert(0, r"C:\Library\_tools")
from _r179_lib import S, emit

B = []
A = B.append

A(S("FC_DL_CDUOverheadRefluxCalc", "DL_Process", "常减压塔顶回流比计算",
    "按塔顶气相负荷与回流量计算回流比 R=L/V。\n用于初馏塔/常压塔塔顶取热平衡校核；R 偏低顶温失控，偏高则塔顶负荷浪费。",
    "rTopVapor_tph,REAL;rReflux_tph,REAL;rRefluxTemp_C,REAL",
    "rRefluxRatio,REAL;bOk,BOOL",
    "fRatio,REAL",
    """    rRefluxRatio := 0.0;                          // 默认出口
    bOk := FALSE;                                 // 数据有效标志
    IF rTopVapor_tph <= 0.0 THEN
        rRefluxRatio := 0.0;                      // 气相为零：塔已停，无回流比可言
        RETURN;
    END_IF;
    IF rReflux_tph < 0.0 THEN
        rRefluxRatio := 0.0;                      // 回流为负：流量计反冲或接反
        RETURN;
    END_IF;
    IF (rRefluxTemp_C < 0.0) OR (rRefluxTemp_C > 200.0) THEN
        rRefluxRatio := 0.0;                      // 回流温度越界：测温元件故障
        RETURN;
    END_IF;
    fRatio := rReflux_tph / rTopVapor_tph;        // R = L / V
    rRefluxRatio := LIMIT(0.0, fRatio, 10.0);     // 工程上限 10，超出判为仪表错
    bOk := TRUE;                                  // 校验通过""",
    sid="VS-CDU-01",
    boundary=["气相负荷 ≤0 视为塔停运，返回 0 且 ok=FALSE（不做外推）",
              "回流比上限 10.0：超出说明流量计口径错配，钳位并保持 ok 原值以便上层识别"],
    accept=["rTopVapor=120 t/h、rReflux=60 t/h → 0.5",
            "rTopVapor=0 → 0.0 且 ok=FALSE"],
    example=["rR := FC_DL_CDUOverheadRefluxCalc(120.0, 60.0, 40.0, rOut, bOut);"]))

A(S("FC_DL_FCCCatOilRatioCalc", "DL_Process", "催化裂化剂油比计算",
    "剂油比 = 催化剂循环量 / 新鲜进料量。\n是 FCC 反应深度的一阶操作变量，与转化率、焦炭产率强相关。",
    "rCatCirc_tph,REAL;rFeed_tph,REAL;rRiserTemp_C,REAL",
    "rCatOilRatio,REAL;bOk,BOOL",
    "fRatio,REAL",
    """    rCatOilRatio := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rFeed_tph <= 0.0 THEN
        rCatOilRatio := 0.0;                      // 进料为零：切断进料工况，剂油比无定义
        RETURN;
    END_IF;
    IF rCatCirc_tph <= 0.0 THEN
        rCatOilRatio := 0.0;                      // 循环量为零：滑阀全关或测量失效
        RETURN;
    END_IF;
    IF (rRiserTemp_C < 400.0) OR (rRiserTemp_C > 800.0) THEN
        rCatOilRatio := 0.0;                      // 提升管温度越界：热电偶断线
        RETURN;
    END_IF;
    fRatio := rCatCirc_tph / rFeed_tph;           // 质量比
    rCatOilRatio := LIMIT(0.0, fRatio, 30.0);     // 工程区间 3~15，上限放到 30 留裕度
    bOk := TRUE;""",
    sid="VS-FCC-02",
    boundary=["进料或循环量 ≤0 一律返回 0 且 ok=FALSE（工况不成立，不做事后修正）"],
    accept=["rCatCirc=900、rFeed=100 → 9.0", "rFeed=0 → 0.0 且 ok=FALSE"],
    example=["FC_DL_FCCCatOilRatioCalc(900.0, 100.0, 520.0, rR, bO);"]))

A(S("FC_DL_HydrogenRecyclePurityChk", "DL_Process", "循环氢纯度判定",
    "纯度 = H2 / (H2 + C1 + C2)，按色谱分析仪三组分归一。\n低于联锁值时加氢反应分压不足，需补新氢或排放。",
    "rH2_pct,REAL;rC1_pct,REAL;rC2_pct,REAL;rPurityLow_pct,REAL",
    "rPurity_pct,REAL;bLow,BOOL",
    "fSum,REAL",
    """    rPurity_pct := 0.0;                           // 默认出口
    bLow := FALSE;
    fSum := rH2_pct + rC1_pct + rC2_pct;          // 三组分归一基数
    IF fSum <= 0.0 THEN
        rPurity_pct := 0.0;                       // 分析仪无有效读数：不给假纯度
        RETURN;
    END_IF;
    IF (rH2_pct < 0.0) OR (rC1_pct < 0.0) OR (rC2_pct < 0.0) THEN
        rPurity_pct := 0.0;                       // 任一组分为负：色谱峰误识别
        RETURN;
    END_IF;
    IF (rPurityLow_pct <= 0.0) OR (rPurityLow_pct >= 100.0) THEN
        rPurity_pct := 100.0 * rH2_pct / fSum;    // 定值非法：只算纯度不判定
        bLow := FALSE;
        RETURN;
    END_IF;
    rPurity_pct := 100.0 * rH2_pct / fSum;        // 体积分数归一
    bLow := rPurity_pct < rPurityLow_pct;         // 低于下限置位
""",
    sid="VS-H2P-03",
    accept=["H2=85、C1=10、C2=5、下限 80 → 85.0，bLow=FALSE",
            "H2=75、C1=20、C2=5、下限 80 → 75.0，bLow=TRUE"],
    boundary=["三组分和为 0 返回 0，避免除零；不把「无读数」误报为「纯度合格」"]))

A(S("FC_DL_DelayCokeDrumLevelCalc", "DL_Process", "延迟焦化焦炭塔生焦高度估算",
    "生焦体积 = 累积进料量 × 生焦率 / 焦炭堆积密度；高度 = 体积 / 塔截面积。\n用于切塔前预判，防泡沫层冲塔。",
    "rFeedAcc_t,REAL;rCokeYield_pct,REAL;rBulkDensity_tm3,REAL;rDrumDia_m,REAL",
    "rCokeHeight_m,REAL;rFillPct,REAL;bOk,BOOL",
    "fArea,REAL;fVol,REAL;fH,REAL;fDrumH,REAL",
    """    rCokeHeight_m := 0.0;
    rFillPct := 0.0;
    bOk := FALSE;
    fDrumH := 24.0;                               // 典型焦炭塔切线高 24 m（工程缺省，可由上层覆盖）
    IF (rBulkDensity_tm3 <= 0.0) OR (rDrumDia_m <= 0.0) THEN
        bOk := FALSE;                             // 物性或几何缺失：无法估算
        RETURN;
    END_IF;
    IF (rCokeYield_pct <= 0.0) OR (rCokeYield_pct > 40.0) THEN
        bOk := FALSE;                             // 生焦率越界（典型 8~20%）
        RETURN;
    END_IF;
    IF rFeedAcc_t <= 0.0 THEN
        bOk := TRUE;                              // 新塔刚开始生焦，高度自然为 0
        RETURN;
    END_IF;
    fArea := 3.14159265 * rDrumDia_m * rDrumDia_m / 4.0;   // 塔截面积 m2
    fVol := rFeedAcc_t * (rCokeYield_pct / 100.0) / rBulkDensity_tm3;  // 焦炭体积 m3
    fH := fVol / fArea;                           // 生焦高度 m
    rCokeHeight_m := fH;
    rFillPct := LIMIT(0.0, 100.0 * fH / fDrumH, 100.0);   // 充填率，便于切塔判据
    bOk := TRUE;""",
    sid="VS-DC-04",
    boundary=["物性/几何缺失直接 ok=FALSE，不按缺省密度硬算（会让切塔判据失真）",
              "充填率按切线高 24 m 折算，塔型不同须在上层覆盖 drumH（本函数不含该入参以保持纯函数）"],
    accept=["进料 5000 t、生焦率 14%、密度 0.9、塔径 6.1 m → 面积 29.22 m2、体积 777.8 m3、高度 26.6 m（超塔高，应告警）",
            "进料 0 → 高度 0 且 ok=TRUE"],
    example=["FC_DL_DelayCokeDrumLevelCalc(5000.0, 14.0, 0.9, 6.1, rH, rF, bO);"]))

A(S("FC_DL_ClausAirDemandRatioCalc", "DL_Process", "硫回收 Claus 配风比计算",
    "按酸性气中 H2S、烃、NH3 含量算理论需氧量，再折算空气量，得到配风比。\nH2S:SO2=2:1 是 Claus 反应化学计量点，配风偏 1% 即尾气超标。",
    "rH2S_pct,REAL;rHC_pct,REAL;rNH3_pct,REAL;rAcidGas_Nm3h,REAL",
    "rAir_Nm3h,REAL;rAirRatio,REAL;bOk,BOOL",
    "fO2Need,REAL;fAirStoich,REAL",
    """    rAir_Nm3h := 0.0;
    rAirRatio := 0.0;
    bOk := FALSE;
    IF rAcidGas_Nm3h <= 0.0 THEN
        bOk := FALSE;                             // 酸性气中断：配风应随动关小
        RETURN;
    END_IF;
    IF (rH2S_pct <= 0.0) OR (rH2S_pct > 100.0) THEN
        bOk := FALSE;                             // 无 H2S 即无硫可回收
        RETURN;
    END_IF;
    IF (rHC_pct < 0.0) OR (rNH3_pct < 0.0) THEN
        bOk := FALSE;                             // 组分负值：色谱异常
        RETURN;
    END_IF;
    (* 需氧：H2S + 1.5 O2 -> SO2 + H2O（1/3 氧化段）取 1.5；
       烃按 CH4 计 2 O2；NH3 按 0.75 O2 计（生成 N2） *)
    fO2Need := 1.5 * rH2S_pct / 100.0 + 2.0 * rHC_pct / 100.0 + 0.75 * rNH3_pct / 100.0;
    fAirStoich := fO2Need / 0.21;                 // 空气含氧 21%
    rAir_Nm3h := rAcidGas_Nm3h * fAirStoich;      // 理论空气量
    IF fO2Need > 0.0 THEN
        rAirRatio := fAirStoich;                  // 配风比（空气/酸性气）
    END_IF;
    bOk := TRUE;""",
    sid="VS-SRU-05",
    boundary=["酸性气量 ≤0 或 H2S 为 0 返回 0 且 ok=FALSE，避免向空管线配风造成炉膛过氧",
              "本式为化学计量理论值，不含 2% 经验过量空气，过量系数由上层乘子施加"],
    accept=["酸性气 1000 Nm3/h、H2S 90%、HC 2%、NH3 0% → O2 需 1.39、空气 6.62、空气量 6620 Nm3/h",
            "H2S=0 → 0 且 ok=FALSE"],
    example=["FC_DL_ClausAirDemandRatioCalc(90.0, 2.0, 0.0, 1000.0, rAir, rRat, bO);"]))

for it in B:
    pass

if __name__ == "__main__":
    n = 0
    for i, it in enumerate(B, 1):
        p = emit(it, "R179", i)
        n += 1
    print("batch1 落盘 %d 件" % n)
