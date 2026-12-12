# -*- coding: utf-8 -*-
"""R181 班1 · C1b 包：撞名撤题后的 9 件换题补位（真换题，非改名蒙混）
撤题：WineMlfCompletion（=WineryMalolacticChk）、UreaNh3Co2MolarRatio（=UreaSynthesisMolarRatioCalc）、
AmmoniaLoopPurgeFlow（=AmmoniaLoopPurgeCalc）、BiomassBoilerFuelRate（=BiomassBoilerFeedRateCalc）、
FlywheelEnergySwing（同名既有）、AnodizeCurrentDensity（=PlatingCurrentDensityCalc）、
AnodizeFilmMassBalance（=Anodize(ing)FilmThicknessCalc）、WoodKilnDryingRate（=LumberKilnDryingRateCalc）、
LeatherChromeUptake（同名既有）。
"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_WineTitratableAcidityCalc", "DL_Process", "葡萄酒可滴定酸度",
      ["可滴定酸 g/L(酒石酸计) = V(NaOH mL) × 当量浓度 N × 75 / 取样体积 mL。",
       "75 为酒石酸当量（mg/meq），滴定酸度决定口感清爽度与降酸工艺量。"],
      [("rVnaoh_mL", "REAL", "耗用 NaOH 体积 mL"), ("rN", "REAL", "NaOH 当量浓度 N"),
       ("rSample_mL", "REAL", "取样体积 mL")],
      [("rTa_gL", "REAL", "可滴定酸 g/L"), ("bOk", "BOOL", "数据有效")],
      """    rTa_gL := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rVnaoh_mL <= 0.0) OR (rVnaoh_mL > 100.0) THEN
        RETURN;                            // 滴定体积越界：终点判错或漏加指示剂
    END_IF;
    IF (rN <= 0.0) OR (rN > 1.0) THEN
        RETURN;                            // 当量浓度越界
    END_IF;
    IF (rSample_mL <= 0.0) OR (rSample_mL > 100.0) THEN
        RETURN;                            // 取样体积越界
    END_IF;
    rTa_gL := rVnaoh_mL * rN * 75.0 / rSample_mL;   // meq×75mg → g/L
    bOk := TRUE;""",
      py="rVnaoh_mL*rN*75.0/rSample_mL",
      vec=dict(rVnaoh_mL=8.4, rN=0.1, rSample_mL=10.0),
      tags=["葡萄酒", "滴定酸度", "酒石酸"], sid="VS-WINE-TA-01",
      boundary=["滴定体积越 (0,100] mL、当量浓度越 (0,1]、取样体积越 (0,100] mL 返回 0 且 ok=FALSE",
                "以酒石酸计；若以硫酸计须乘 0.653，两种口径在对照国标时不可混用"],
      example="rT := FC_DL_WineTitratableAcidityCalc(8.4, 0.1, 10.0, rOut, bOk);"),

    Q("FC_DL_BlowMoldParisonStretchCalc", "DL_Process", "吹塑型坯拉伸比",
      ["纵向拉伸比 = 制品高度 / 型坯长度；周向拉伸比 = 制品外径 / 型坯外径；面积比取两者乘积。",
       "面积拉伸比 8~14 为 HDPE 吹塑的安全窗口，超出则壁厚不均或熔体破裂。"],
      [("rHeight_mm", "REAL", "制品高度 mm"), ("rParisonL_mm", "REAL", "型坯长度 mm"),
       ("rDia_mm", "REAL", "制品外径 mm"), ("rParisonD_mm", "REAL", "型坯外径 mm")],
      [("rStretchArea", "REAL", "面积拉伸比"), ("bOk", "BOOL", "数据有效")],
      """    rStretchArea := 0.0;                   // 默认安全出口
    bOk := FALSE;
    IF (rParisonL_mm <= 0.0) OR (rParisonL_mm > 2000.0) THEN
        RETURN;                            // 型坯长度越界：挤出量设定错
    END_IF;
    IF (rParisonD_mm <= 0.0) OR (rParisonD_mm > 300.0) THEN
        RETURN;                            // 型坯外径越界
    END_IF;
    IF (rHeight_mm <= 0.0) OR (rDia_mm <= 0.0) THEN
        RETURN;                            // 制品尺寸为零
    END_IF;
    rStretchArea := (rHeight_mm / rParisonL_mm) * (rDia_mm / rParisonD_mm);   // 纵×周
    bOk := TRUE;""",
      py="(rHeight_mm/rParisonL_mm)*(rDia_mm/rParisonD_mm)",
      vec=dict(rHeight_mm=500.0, rParisonL_mm=250.0, rDia_mm=120.0, rParisonD_mm=45.0),
      tags=["吹塑", "拉伸比", "HDPE", "成型"], sid="VS-BLOW-STRETCH-01",
      boundary=["型坯长度越 (0,2000] mm、外径越 (0,300] mm、制品尺寸为零返回 0 且 ok=FALSE",
                "按外径比；薄壁件须用中径比，两者在壁厚 3 mm 以下差可达 6%"],
      example="rS := FC_DL_BlowMoldParisonStretchCalc(500.0, 250.0, 120.0, 45.0, rOut, bOk);"),

    Q("FC_DL_BlowMoldCoolingTimeCalc", "DL_Process", "吹塑冷却时间估算",
      ["冷却时间 t = 0.8 × s² / α，s 为壁厚 mm，α 为有效热扩散率 mm²/s。",
       "冷却占成型周期 50~70%，每减 1 s 冷却约增产 4%，但过早脱模会翘曲收缩。"],
      [("rWall_mm", "REAL", "制品壁厚 mm"), ("rAlpha_mm2s", "REAL", "有效热扩散率 mm²/s")],
      [("rCool_s", "REAL", "冷却时间 s"), ("bOk", "BOOL", "数据有效")],
      """    rCool_s := 0.0;                        // 默认安全出口
    bOk := FALSE;
    IF (rWall_mm <= 0.0) OR (rWall_mm > 20.0) THEN
        RETURN;                            // 壁厚越界
    END_IF;
    IF (rAlpha_mm2s <= 0.0) OR (rAlpha_mm2s > 1.0) THEN
        RETURN;                            // 热扩散率越界
    END_IF;
    rCool_s := 0.8 * rWall_mm * rWall_mm / rAlpha_mm2s;   // 一维导热近似
    bOk := TRUE;""",
      py="0.8*rWall_mm*rWall_mm/rAlpha_mm2s",
      vec=dict(rWall_mm=2.0, rAlpha_mm2s=0.09),
      tags=["吹塑", "冷却", "成型周期"], sid="VS-BLOW-COOL-01",
      boundary=["壁厚越 (0,20] mm、热扩散率越 (0,1] mm²/s 返回 0 且 ok=FALSE",
                "0.8 为单面冷却的工程系数；双面吹气冷却可取 0.4，模具温差大时须另标定"],
      example="rT := FC_DL_BlowMoldCoolingTimeCalc(2.0, 0.09, rOut, bOk);"),

    Q("FC_DL_BiomassAshBaseAcidRatioCalc", "DL_Process", "生物质灰碱酸比",
      ["B/A = (CaO + MgO + K2O + Na2O) / (SiO2 + Al2O3 + TiO2)，均为灰成分质量百分数。",
       "B/A > 1.0 属结渣倾向严重，是生物质锅炉选型与掺烧比例的首要判据。"],
      [("rCaO", "REAL", "CaO %"), ("rMgO", "REAL", "MgO %"), ("rK2O", "REAL", "K2O %"),
       ("rNa2O", "REAL", "Na2O %"), ("rSiO2", "REAL", "SiO2 %"), ("rAl2O3", "REAL", "Al2O3 %"),
       ("rTiO2", "REAL", "TiO2 %")],
      [("rBaRatio", "REAL", "碱酸比"), ("bOk", "BOOL", "数据有效")],
      """    rBaRatio := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rCaO < 0.0) OR (rMgO < 0.0) OR (rK2O < 0.0) OR (rNa2O < 0.0) THEN
        RETURN;                            // 碱性组分出现负值：分析单错
    END_IF;
    IF (rSiO2 < 0.0) OR (rAl2O3 < 0.0) OR (rTiO2 < 0.0) THEN
        RETURN;                            // 酸性组分为负
    END_IF;
    IF (rSiO2 + rAl2O3 + rTiO2) <= 0.0001 THEN
        RETURN;                            // 酸性组分全零：分母保护
    END_IF;
    rBaRatio := (rCaO + rMgO + rK2O + rNa2O) / (rSiO2 + rAl2O3 + rTiO2);   // 碱/酸
    bOk := TRUE;""",
      py="(rCaO+rMgO+rK2O+rNa2O)/(rSiO2+rAl2O3+rTiO2)",
      vec=dict(rCaO=22.0, rMgO=6.0, rK2O=8.0, rNa2O=2.0, rSiO2=28.0, rAl2O3=6.0, rTiO2=1.0),
      tags=["生物质", "灰成分", "结渣", "锅炉"], sid="VS-BIO-BA-01",
      boundary=["任一氧化物为负、酸性组分合计为零返回 0 且 ok=FALSE",
                "氧化物均须归一化到 100%；未归一化的分析单会使比值偏差 5~15%"],
      example="rB := FC_DL_BiomassAshBaseAcidRatioCalc(22.0, 6.0, 8.0, 2.0, 28.0, 6.0, 1.0, rOut, bOk);"),

    Q("FC_DL_FlywheelSelfDischargeCalc", "DL_Process", "飞轮储能自放电率",
      ["自放电率 %/h = (1 − √(E2/E1)) / h × 100，E 正比于转速平方。",
       "自放电率高于 5 %/h 通常是真空度劣化或磁轴承涡流损耗增大，是状态检修的敏感指标。"],
      [("rW1_rpm", "REAL", "静置起始转速 rpm"), ("rW2_rpm", "REAL", "静置结束转速 rpm"),
       ("rHours", "REAL", "静置时长 h")],
      [("rSd_pcth", "REAL", "自放电率 %/h"), ("bOk", "BOOL", "数据有效")],
      """    rSd_pcth := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rW1_rpm <= 0.0) OR (rW1_rpm > 60000.0) THEN
        RETURN;                            // 起始转速越界
    END_IF;
    IF (rW2_rpm <= 0.0) OR (rW2_rpm > rW1_rpm) THEN
        RETURN;                            // 结束转速非法：转子仍在升速
    END_IF;
    IF (rHours <= 0.0) OR (rHours > 240.0) THEN
        RETURN;                            // 静置时长越界
    END_IF;
    rSd_pcth := (1.0 - SQRT(rW2_rpm / rW1_rpm)) / rHours * 100.0;   // 转速比开方后折能比
    bOk := TRUE;""",
      py="(1.0-math.sqrt(rW2_rpm/rW1_rpm))/rHours*100.0",
      vec=dict(rW1_rpm=24000.0, rW2_rpm=22800.0, rHours=2.0),
      tags=["储能", "飞轮", "自放电", "真空"], sid="VS-FLY-SD-01",
      boundary=["起始转速越 (0,60000]、结束转速非法、静置时长越 (0,240] h 返回 0 且 ok=FALSE",
                "按转速平方折算能量；含辅助电源功耗的整机自放电须另加静态功耗项"],
      example="rS := FC_DL_FlywheelSelfDischargeCalc(24000.0, 22800.0, 2.0, rOut, bOk);"),

    Q("FC_DL_AnodizeDwellTimeCalc", "DL_Process", "阳极氧化氧化时间",
      ["氧化时间 min = 目标膜厚 μm / (基准生长速率 μm/min × 温度系数)。",
       "温度每升 1 ℃ 膜生长加快但孔隙率上升，20 ℃ 为硫酸阳极氧化的标准标定点。"],
      [("rThkTarget_um", "REAL", "目标膜厚 μm"), ("rRate0_umpm", "REAL", "20 ℃ 基准生长速率 μm/min"),
       ("rTemp_C", "REAL", "槽液温度 ℃")],
      [("rDwell_min", "REAL", "氧化时间 min"), ("bOk", "BOOL", "数据有效")],
      """    rDwell_min := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rThkTarget_um <= 0.0) OR (rThkTarget_um > 60.0) THEN
        RETURN;                            // 目标膜厚越界：硬质氧化才能到 60 μm 以上
    END_IF;
    IF (rRate0_umpm <= 0.0) OR (rRate0_umpm > 2.0) THEN
        RETURN;                            // 生长速率越界
    END_IF;
    IF (rTemp_C < 15.0) OR (rTemp_C > 30.0) THEN
        RETURN;                            // 槽温越界：超出硫酸阳极氧化工艺窗口
    END_IF;
    rDwell_min := rThkTarget_um / (rRate0_umpm * (1.0 + 0.04 * (rTemp_C - 20.0)));   // 线性温补
    bOk := TRUE;""",
      py="rThkTarget_um/(rRate0_umpm*(1.0+0.04*(rTemp_C-20.0)))",
      vec=dict(rThkTarget_um=15.0, rRate0_umpm=0.4, rTemp_C=21.0),
      tags=["阳极氧化", "氧化时间", "槽温", "硫酸"], sid="VS-ANO-TIME-01",
      boundary=["目标膜厚越 (0,60] μm、生长速率越 (0,2]、槽温越 [15,30] ℃ 返回 0 且 ok=FALSE",
                "4%/℃ 为线性温补近似，实测在 18~24 ℃ 区间偏差 <5%；硬质氧化须改用低温配方"],
      example="rD := FC_DL_AnodizeDwellTimeCalc(15.0, 0.4, 21.0, rOut, bOk);"),

    Q("FC_DL_AnodizeBathAlAccumCalc", "DL_Process", "阳极氧化槽液铝离子累积",
      ["铝累积 g/L = 累计溶铝质量 / 槽液体积；硫酸阳极氧化槽上限 20 g/L。",
       "铝离子超限使膜层发暗、耐蚀性下降，须部分换槽或加除铝剂，是槽液寿命的主控项。"],
      [("rAlDissolved_kg", "REAL", "累计溶出铝 kg"), ("rBath_L", "REAL", "槽液体积 L"),
       ("rMakeup_L", "REAL", "累计补加水 L")],
      [("rAl_gL", "REAL", "铝离子浓度 g/L"), ("bOk", "BOOL", "数据有效")],
      """    rAl_gL := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rAlDissolved_kg < 0.0) OR (rAlDissolved_kg > 500.0) THEN
        RETURN;                            // 溶铝量越界
    END_IF;
    IF (rBath_L <= 0.0) OR (rBath_L > 100000.0) THEN
        RETURN;                            // 槽体积越界：液位计故障
    END_IF;
    IF (rMakeup_L < 0.0) OR (rMakeup_L > 100000.0) THEN
        RETURN;                            // 补加水越界
    END_IF;
    rAl_gL := rAlDissolved_kg * 1000.0 / (rBath_L + rMakeup_L);   // kg→g 除有效体积
    bOk := TRUE;""",
      py="rAlDissolved_kg*1000.0/(rBath_L+rMakeup_L)",
      vec=dict(rAlDissolved_kg=3.0, rBath_L=6000.0, rMakeup_L=1500.0),
      tags=["阳极氧化", "铝离子", "槽液", "硫酸"], sid="VS-ANO-AL-01",
      boundary=["溶铝量越 [0,500] kg、槽体积越 (0,1e5] L、补加水越界返回 0 且 ok=FALSE",
                "累计法不含带出损失；按补水量折算的有效体积已近似扣除带出，误差约 3%"],
      example="rA := FC_DL_AnodizeBathAlAccumCalc(3.0, 6000.0, 1500.0, rOut, bOk);"),

    Q("FC_DL_WoodKilnHeatDemandCalc", "DL_Process", "木材窑干热量需求",
      ["热量 kWh = 蒸发水量 kg × (2500 + 1.9 × 排汽温度 ℃) / 3600。",
       "用于校核窑内换热器面积与热源容量，水分蒸发潜热占窑干能耗 80% 以上。"],
      [("rWater_kg", "REAL", "需蒸发水量 kg"), ("rExhaust_C", "REAL", "排汽温度 ℃")],
      [("rHeat_kWh", "REAL", "热量需求 kWh"), ("bOk", "BOOL", "数据有效")],
      """    rHeat_kWh := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rWater_kg <= 0.0) OR (rWater_kg > 200000.0) THEN
        RETURN;                            // 蒸发量越界
    END_IF;
    IF (rExhaust_C < 20.0) OR (rExhaust_C > 120.0) THEN
        RETURN;                            // 排汽温度越界：湿度传感器错
    END_IF;
    rHeat_kWh := rWater_kg * (2500.0 + 1.9 * rExhaust_C) / 3600.0;   // kJ→kWh
    bOk := TRUE;""",
      py="rWater_kg*(2500.0+1.9*rExhaust_C)/3600.0",
      vec=dict(rWater_kg=1000.0, rExhaust_C=60.0),
      tags=["木材", "热耗", "蒸发", "换热器"], sid="VS-WOOD-HEAT-01",
      boundary=["蒸发量越 (0,2e5] kg、排汽温度越 [20,120] ℃ 返回 0 且 ok=FALSE",
                "2500 kJ/kg 为 0 ℃ 汽化潜热近似 + 1.9 为水汽比热；未计木材升温与窑体散热 12~18%"],
      example="rQ := FC_DL_WoodKilnHeatDemandCalc(1000.0, 60.0, rOut, bOk);"),

    Q("FC_DL_LeatherShrinkTempMarginChk", "DL_Process", "皮革收缩温度余量判据",
      ["余量 K = 收缩温度 Ts − 工艺最高温度；余量 < 8 K 判风险。",
       "铬鞣革 Ts 应 ≥ 100 ℃，余量不足在染色/烘干段会出现面积收缩与粒面粗皱。"],
      [("rTs_C", "REAL", "收缩温度 ℃"), ("rTproc_C", "REAL", "工艺最高温度 ℃")],
      [("rMargin_K", "REAL", "温度余量 K"), ("bOk", "BOOL", "判据有效")],
      """    rMargin_K := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rTs_C < 60.0) OR (rTs_C > 150.0) THEN
        RETURN;                            // 收缩温度越界：收缩仪未校准
    END_IF;
    IF (rTproc_C < 0.0) OR (rTproc_C > 150.0) THEN
        RETURN;                            // 工艺温度越界
    END_IF;
    rMargin_K := rTs_C - rTproc_C;         // 余量
    bOk := (rMargin_K >= 8.0);             // 8 K 为工艺安全余量
""",
      py="rTs_C-rTproc_C",
      vec=dict(rTs_C=105.0, rTproc_C=85.0),
      tags=["制革", "收缩温度", "耐热", "粒面"], sid="VS-LEA-TS-01",
      boundary=["收缩温度越 [60,150] ℃、工艺温度越 [0,150] ℃ 返回 0 且 ok=FALSE",
                "余量 ≥8 K 时 bOk=TRUE；该阈值适用于铬鞣革，植鞣革 Ts 仅 70~80 ℃ 须另定"],
      example="rM := FC_DL_LeatherShrinkTempMarginChk(105.0, 85.0, rOut, bOk);"),
]
