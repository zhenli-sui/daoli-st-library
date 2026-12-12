# -*- coding: utf-8 -*-
"""R181 班1 · C2b 包：B7 空白行业 18 件 + B8 仿真模型 6 件 + B6 输送设备 4 件"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_ChlorAlkaliCurrentEffCalc", "DL_Process", "氯碱离子膜电流效率",
      ["电流效率 % = 实际产碱 / 理论产碱 × 100；理论产碱 kg/h = 电流 kA × 1.492（NaOH 电化当量）。",
       "电流效率跌破 94% 通常意味着膜老化或盐水杂质超标，是换膜决策的第一指标。"],
      [("rCurrent_kA", "REAL", "电解电流 kA"), ("rNaOH_kgh", "REAL", "实际产碱 kg/h")],
      [("rEff_pct", "REAL", "电流效率 %"), ("bOk", "BOOL", "数据有效")],
      """    rEff_pct := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rCurrent_kA <= 0.0) OR (rCurrent_kA > 30.0) THEN
        RETURN;                            // 电流越界：单槽电流一般 5~20 kA
    END_IF;
    IF (rNaOH_kgh <= 0.0) OR (rNaOH_kgh > 60000.0) THEN
        RETURN;                            // 产碱越界
    END_IF;
    rEff_pct := rNaOH_kgh / (rCurrent_kA * 1.492) * 100.0;   // 实际/理论
    bOk := TRUE;""",
      py="rNaOH_kgh/(rCurrent_kA*1.492)*100.0",
      vec=dict(rCurrent_kA=100.0, rNaOH_kgh=134.0),
      tags=["化工", "氯碱", "电解", "电流效率"], sid="VS-CLAL-EFF-01",
      boundary=["电流越 (0,30] kA、产碱越 (0,60000] kg/h 返回 0 且 ok=FALSE",
                "1.492 kg/(kA·h) 为 NaOH 电化当量；按 100% 碱液计，32% 商品碱须先折纯"],
      example="rE := FC_DL_ChlorAlkaliCurrentEffCalc(100.0, 134.0, rOut, bOk);"),

    Q("FC_DL_ChlorAlkaliBrineReturnCalc", "DL_Process", "氯碱淡盐水返卤比",
      ["返卤比 = 淡盐水回流量 / 精盐水进料量；常规 0.15~0.35。",
       "返卤比过高使盐水浓度下降、槽电压上升；过低则盐损失增大，是盐水工段的核心平衡量。"],
      [("rReturn_m3h", "REAL", "淡盐水回流 m³/h"), ("rFeed_m3h", "REAL", "精盐水进料 m³/h")],
      [("rRatio", "REAL", "返卤比"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rFeed_m3h <= 0.0) OR (rFeed_m3h > 1000.0) THEN
        RETURN;                            // 进料越界：流量计故障
    END_IF;
    IF (rReturn_m3h < 0.0) OR (rReturn_m3h > 1000.0) THEN
        RETURN;                            // 回流越界
    END_IF;
    rRatio := rReturn_m3h / rFeed_m3h;     // 体积比
    bOk := TRUE;""",
      py="rReturn_m3h/rFeed_m3h",
      vec=dict(rReturn_m3h=30.0, rFeed_m3h=120.0),
      tags=["化工", "氯碱", "盐水", "返卤"], sid="VS-CLAL-BRINE-01",
      boundary=["进料越 (0,1000]、回流越 [0,1000] m³/h 返回 0 且 ok=FALSE",
                "按体积比；密度随浓度变化 3~5%，精确物料平衡须用质量流量"],
      example="rR := FC_DL_ChlorAlkaliBrineReturnCalc(30.0, 120.0, rOut, bOk);"),

    Q("FC_DL_YellowPhosphorusElectrodeRateCalc", "DL_Process", "黄磷电炉电极消耗",
      ["电极消耗 kg/t = 电极消耗质量 kg / 黄磷产量 t。",
       "黄磷电炉电极单耗 15~25 kg/t，突增说明电极糊质量或炉料配比失控。"],
      [("rElectrode_kg", "REAL", "电极消耗 kg"), ("rProduct_t", "REAL", "黄磷产量 t")],
      [("rRate_kgt", "REAL", "电极单耗 kg/t"), ("bOk", "BOOL", "数据有效")],
      """    rRate_kgt := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rProduct_t <= 0.0) OR (rProduct_t > 200.0) THEN
        RETURN;                            // 产量越界
    END_IF;
    IF (rElectrode_kg < 0.0) OR (rElectrode_kg > 10000.0) THEN
        RETURN;                            // 消耗量越界
    END_IF;
    rRate_kgt := rElectrode_kg / rProduct_t;   // 单耗
    bOk := TRUE;""",
      py="rElectrode_kg/rProduct_t",
      vec=dict(rElectrode_kg=4000.0, rProduct_t=200.0),
      tags=["化工", "黄磷", "电炉", "电极"], sid="VS-P4-ELEC-01",
      boundary=["产量越 (0,200] t、消耗越 [0,10000] kg 返回 0 且 ok=FALSE",
                "按单班口径；跨班核算须扣除交接班在炉料，否则单耗偏差 5~8%"],
      example="rR := FC_DL_YellowPhosphorusElectrodeRateCalc(4000.0, 200.0, rOut, bOk);"),

    Q("FC_DL_CalciumCarbideGasYieldCalc", "DL_Process", "电石发气量",
      ["发气量 L/kg = 乙炔体积 L / 电石质量 kg（标准状态 20 ℃、101.3 kPa）。",
       "发气量 295 L/kg 为一级品门槛，低于 260 属劣质电石，直接拖低 PVC 收率。"],
      [("rGas_L", "REAL", "乙炔体积 L"), ("rCarbide_kg", "REAL", "电石质量 kg")],
      [("rYield_Lkg", "REAL", "发气量 L/kg"), ("bOk", "BOOL", "数据有效")],
      """    rYield_Lkg := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rCarbide_kg <= 0.0) OR (rCarbide_kg > 1000.0) THEN
        RETURN;                            // 电石质量越界
    END_IF;
    IF (rGas_L <= 0.0) OR (rGas_L > 400000.0) THEN
        RETURN;                            // 气量越界
    END_IF;
    rYield_Lkg := rGas_L / rCarbide_kg;     // 体积/质量
    bOk := TRUE;""",
      py="rGas_L/rCarbide_kg",
      vec=dict(rGas_L=29500.0, rCarbide_kg=100.0),
      tags=["化工", "电石", "发气量", "乙炔"], sid="VS-CAC2-GAS-01",
      boundary=["电石质量越 (0,1000]、气量越 (0,4e5] L 返回 0 且 ok=FALSE",
                "20 ℃ 标况口径；0 ℃ 标况下同一样品读数高约 7%，检验报告须注明基准"],
      example="rY := FC_DL_CalciumCarbideGasYieldCalc(29500.0, 100.0, rOut, bOk);"),

    Q("FC_DL_SiliconeCyclicsYieldCalc", "DL_Process", "有机硅环体收率",
      ["环体收率 % = (D4 质量 + D5 质量) / 粗单体质量 × 100。",
       "环体收率是甲基氯硅烷水解裂解工段的核心经济指标，收率每降 1 点成本升 2.4%。"],
      [("rD4_kg", "REAL", "D4 质量 kg"), ("rD5_kg", "REAL", "D5 质量 kg"),
       ("rCrude_kg", "REAL", "粗单体质量 kg")],
      [("rYield_pct", "REAL", "环体收率 %"), ("bOk", "BOOL", "数据有效")],
      """    rYield_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rCrude_kg <= 0.0) OR (rCrude_kg > 100000.0) THEN
        RETURN;                            // 粗单体越界
    END_IF;
    IF (rD4_kg < 0.0) OR (rD5_kg < 0.0) THEN
        RETURN;                            // 组分质量为负
    END_IF;
    IF (rD4_kg + rD5_kg) > rCrude_kg THEN
        RETURN;                            // 产出大于投入：计量口径混用
    END_IF;
    rYield_pct := (rD4_kg + rD5_kg) / rCrude_kg * 100.0;   // 环体/粗单体
    bOk := TRUE;""",
      py="(rD4_kg+rD5_kg)/rCrude_kg*100.0",
      vec=dict(rD4_kg=3200.0, rD5_kg=800.0, rCrude_kg=10000.0),
      tags=["化工", "有机硅", "环体", "收率"], sid="VS-SIL-CYC-01",
      boundary=["粗单体越 (0,1e5] kg、组分为负、产出大于投入返回 0 且 ok=FALSE",
                "只计 D4/D5；D3 与 D6 视客户口径可并入，须在报告中注明统计边界"],
      example="rY := FC_DL_SiliconeCyclicsYieldCalc(3200.0, 800.0, 10000.0, rOut, bOk);"),

    Q("FC_DL_TiO2AcidDigestRateCalc", "DL_Process", "硫酸法钛白酸解率",
      ["酸解率 % = 可溶性 TiO2 / 总 TiO2 × 100。",
       "酸解率低于 95% 说明矿粉粒度或酸浓度不足，未解矿会在水解段形成粗颗粒影响白度。"],
      [("rSol_kg", "REAL", "可溶 TiO2 kg"), ("rTotal_kg", "REAL", "总 TiO2 kg")],
      [("rRate_pct", "REAL", "酸解率 %"), ("bOk", "BOOL", "数据有效")],
      """    rRate_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rTotal_kg <= 0.0) OR (rTotal_kg > 100000.0) THEN
        RETURN;                            // 总量越界
    END_IF;
    IF (rSol_kg < 0.0) OR (rSol_kg > rTotal_kg) THEN
        RETURN;                            // 可溶量越界：分析或计量错
    END_IF;
    rRate_pct := rSol_kg / rTotal_kg * 100.0;   // 可溶/总
    bOk := TRUE;""",
      py="rSol_kg/rTotal_kg*100.0",
      vec=dict(rSol_kg=9600.0, rTotal_kg=10000.0),
      tags=["化工", "钛白", "酸解", "收率"], sid="VS-TIO2-ACID-01",
      boundary=["总量越 (0,1e5] kg、可溶量越界返回 0 且 ok=FALSE",
                "以 TiO2 计而非矿粉计；按矿粉计会因品位差异产生 10~30% 的假偏差"],
      example="rR := FC_DL_TiO2AcidDigestRateCalc(9600.0, 10000.0, rOut, bOk);"),

    Q("FC_DL_CarbonBlackOilAbsorbCalc", "DL_Process", "炭黑吸油值",
      ["吸油值 ml/100g = 吸油体积 mL / 炭黑质量 g × 100。",
       "吸油值反映炭黑结构度，直接决定胶料门尼粘度与补强性，是炭黑分级的主参数。"],
      [("rOil_mL", "REAL", "吸油体积 mL"), ("rMass_g", "REAL", "炭黑质量 g")],
      [("rOan_ml100g", "REAL", "吸油值 mL/100g"), ("bOk", "BOOL", "数据有效")],
      """    rOan_ml100g := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rMass_g <= 0.0) OR (rMass_g > 1000.0) THEN
        RETURN;                            // 质量越界
    END_IF;
    IF (rOil_mL < 0.0) OR (rOil_mL > 1000.0) THEN
        RETURN;                            // 吸油体积越界
    END_IF;
    rOan_ml100g := rOil_mL / rMass_g * 100.0;   // 归一化到 100 g
    bOk := TRUE;""",
      py="rOil_mL/rMass_g*100.0",
      vec=dict(rOil_mL=12.5, rMass_g=10.0),
      tags=["化工", "炭黑", "吸油值", "结构度"], sid="VS-CB-OAN-01",
      boundary=["质量越 (0,1000] g、吸油体积越 [0,1000] mL 返回 0 且 ok=FALSE",
                "D BP 法（邻苯二甲酸二丁酯）口径；石蜡油法读数低 8~12%，两法不可混比"],
      example="rO := FC_DL_CarbonBlackOilAbsorbCalc(12.5, 10.0, rOut, bOk);"),

    Q("FC_DL_DyeStrengthConversionCalc", "DL_Process", "染料力份换算",
      ["力份 % = 标样用量 / 试样用量 × 100（同色深度下）。",
       "力份是染料计价与配方换算的基准，偏差 3% 即引起批次色差投诉。"],
      [("rStd_g", "REAL", "标样用量 g"), ("rSample_g", "REAL", "试样用量 g")],
      [("rStrength_pct", "REAL", "力份 %"), ("bOk", "BOOL", "数据有效")],
      """    rStrength_pct := 0.0;                  // 默认安全出口
    bOk := FALSE;
    IF (rSample_g <= 0.0) OR (rSample_g > 100.0) THEN
        RETURN;                            // 试样用量越界
    END_IF;
    IF (rStd_g <= 0.0) OR (rStd_g > 100.0) THEN
        RETURN;                            // 标样用量越界
    END_IF;
    rStrength_pct := rStd_g / rSample_g * 100.0;   // 用量反比
    bOk := TRUE;""",
      py="rStd_g/rSample_g*100.0",
      vec=dict(rStd_g=0.98, rSample_g=1.0),
      tags=["染料", "力份", "色差", "配方"], sid="VS-DYE-STR-01",
      boundary=["两用量越 (0,100] g 返回 0 且 ok=FALSE",
                "同色深度法；仪器测色须用 K/S 值积分，目视法在小力份差时误差达 2~3%"],
      example="rS := FC_DL_DyeStrengthConversionCalc(0.98, 1.0, rOut, bOk);"),

    Q("FC_DL_PesticideEmulsionStabilityCalc", "DL_Process", "农药乳油乳液稳定性",
      ["稳定性 % = (1 − 析出体积 / 总体系体积) × 100。",
       "稀释 200 倍后 1 h 析出油 ≤2% 为合格，超限说明乳化剂配比或水质硬度不适配。"],
      [("rSep_mL", "REAL", "析出体积 mL"), ("rTotal_mL", "REAL", "总体积 mL")],
      [("rStab_pct", "REAL", "乳液稳定性 %"), ("bOk", "BOOL", "数据有效")],
      """    rStab_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rTotal_mL <= 0.0) OR (rTotal_mL > 5000.0) THEN
        RETURN;                            // 总体积越界
    END_IF;
    IF (rSep_mL < 0.0) OR (rSep_mL > rTotal_mL) THEN
        RETURN;                            // 析出大于总体积：读数或量筒错
    END_IF;
    rStab_pct := (1.0 - rSep_mL / rTotal_mL) * 100.0;   // 未析出占比
    bOk := TRUE;""",
      py="(1.0-rSep_mL/rTotal_mL)*100.0",
      vec=dict(rSep_mL=1.0, rTotal_mL=100.0),
      tags=["农药", "乳液", "稳定性", "制剂"], sid="VS-PEST-EMUL-01",
      boundary=["总体积越 (0,5000] mL、析出大于总体积返回 0 且 ok=FALSE",
                "标准硬度水（342 mg/L 以 CaCO3 计）口径；用纯水测会系统性高估稳定性"],
      example="rS := FC_DL_PesticideEmulsionStabilityCalc(1.0, 100.0, rOut, bOk);"),

    Q("FC_DL_GelatinBloomStrengthCalc", "DL_Process", "明胶冻力浓度修正",
      ["冻力 = 实测冻力 × (6.67 / 实测浓度 %)，6.67% 为标定浓度。",
       "冻力（Bloom）须统一到 6.67% 浓度才能比价，否则同批胶在不同浓度下读数差 20% 以上。"],
      [("rBloom", "REAL", "实测冻力 g"), ("rConc_pct", "REAL", "实测浓度 %")],
      [("rBloomStd", "REAL", "折算冻力 g"), ("bOk", "BOOL", "数据有效")],
      """    rBloomStd := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rBloom <= 0.0) OR (rBloom > 500.0) THEN
        RETURN;                            // 冻力越界：冻力仪未校准
    END_IF;
    IF (rConc_pct <= 0.0) OR (rConc_pct > 20.0) THEN
        RETURN;                            // 浓度越界
    END_IF;
    rBloomStd := rBloom * (6.67 / rConc_pct);   // 线性浓度修正
    bOk := TRUE;""",
      py="rBloom*(6.67/rConc_pct)",
      vec=dict(rBloom=240.0, rConc_pct=6.0),
      tags=["明胶", "冻力", "bloom", "浓度"], sid="VS-GEL-BLOOM-01",
      boundary=["冻力越 (0,500] g、浓度越 (0,20] % 返回 0 且 ok=FALSE",
                "线性修正为工程近似；冻力与浓度实为幂律关系（指数约 0.9），偏离标定浓度 2 点以上误差升到 5%"],
      example="rB := FC_DL_GelatinBloomStrengthCalc(240.0, 6.0, rOut, bOk);"),

    Q("FC_DL_CaneSugarMassecuiteBrixCalc", "DL_Process", "糖膏锤度与纯度",
      ["锤度 = 固形物 / 糖膏总量 × 100；纯度 = 蔗糖 / 固形物 × 100。",
       "煮糖终点按锤度 92~94 控制，纯度决定结晶收率与废蜜糖分损失。"],
      [("rSolids_kg", "REAL", "固形物 kg"), ("rMassecuite_kg", "REAL", "糖膏总量 kg"),
       ("rSucrose_kg", "REAL", "蔗糖 kg")],
      [("rBrix_pct", "REAL", "锤度 %"), ("rPurity_pct", "REAL", "纯度 %"),
       ("bOk", "BOOL", "数据有效")],
      """    rBrix_pct := 0.0;                      // 默认安全出口
    rPurity_pct := 0.0;
    bOk := FALSE;
    IF (rMassecuite_kg <= 0.0) OR (rMassecuite_kg > 200000.0) THEN
        RETURN;                            // 糖膏量越界
    END_IF;
    IF (rSolids_kg <= 0.0) OR (rSolids_kg > rMassecuite_kg) THEN
        RETURN;                            // 固形物越界
    END_IF;
    IF (rSucrose_kg < 0.0) OR (rSucrose_kg > rSolids_kg) THEN
        RETURN;                            // 蔗糖大于固形物：分析错
    END_IF;
    rBrix_pct := rSolids_kg / rMassecuite_kg * 100.0;       // 锤度
    rPurity_pct := rSucrose_kg / rSolids_kg * 100.0;        // 纯度
    bOk := TRUE;""",
      py="rSolids_kg/rMassecuite_kg*100.0",
      vec=dict(rSolids_kg=93000.0, rMassecuite_kg=100000.0, rSucrose_kg=79000.0),
      tags=["食品", "制糖", "糖膏", "锤度"], sid="VS-SUG-BRIX-01",
      boundary=["糖膏量越 (0,2e5] kg、固形物越界、蔗糖大于固形物返回 0 且 ok=FALSE",
                "锤度按质量分数；折光锤度在过饱和糖膏中偏高 1~2 点，不能直接替代"],
      example="rB := FC_DL_CaneSugarMassecuiteBrixCalc(93000.0, 100000.0, 79000.0, rBx, rPu, bOk);"),

    Q("FC_DL_MsgGlutamateYieldCalc", "DL_Process", "味精谷氨酸收率",
      ["收率 % = 谷氨酸产量 kg / 投糖量 kg × 100（以葡萄糖计）。",
       "发酵产酸率 12~15%、提取收率 92~95%，综合收率是味精成本的第一杠杆。"],
      [("rGlu_kg", "REAL", "谷氨酸产量 kg"), ("rSugar_kg", "REAL", "投糖量 kg")],
      [("rYield_pct", "REAL", "收率 %"), ("bOk", "BOOL", "数据有效")],
      """    rYield_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rSugar_kg <= 0.0) OR (rSugar_kg > 500000.0) THEN
        RETURN;                            // 投糖越界
    END_IF;
    IF (rGlu_kg < 0.0) OR (rGlu_kg > rSugar_kg) THEN
        RETURN;                            // 产酸大于投糖：质量口径混用
    END_IF;
    rYield_pct := rGlu_kg / rSugar_kg * 100.0;   // 产/投
    bOk := TRUE;""",
      py="rGlu_kg/rSugar_kg*100.0",
      vec=dict(rGlu_kg=62000.0, rSugar_kg=100000.0),
      tags=["食品", "味精", "谷氨酸", "收率"], sid="VS-MSG-YIELD-01",
      boundary=["投糖越 (0,5e5] kg、产酸大于投糖返回 0 且 ok=FALSE",
                "以葡萄糖计；折纯糖浆（DE 值 42~99）须先乘以葡萄糖当量，否则收率虚高"],
      example="rY := FC_DL_MsgGlutamateYieldCalc(62000.0, 100000.0, rOut, bOk);"),

    Q("FC_DL_StarchLactateResidualCalc", "DL_Process", "淀粉乳残酸含量",
      ["残酸 % = 乳酸浓度 g/L / 淀粉乳浓度 g/L × 100。",
       "残酸超 0.15% 会抑制后续酶解并腐蚀设备，是淀粉洗涤工段的关键放行项。"],
      [("rLactic_gL", "REAL", "乳酸 g/L"), ("rSlurry_gL", "REAL", "淀粉乳浓度 g/L")],
      [("rResid_pct", "REAL", "残酸 %"), ("bOk", "BOOL", "数据有效")],
      """    rResid_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rSlurry_gL <= 0.0) OR (rSlurry_gL > 800.0) THEN
        RETURN;                            // 淀粉乳浓度越界
    END_IF;
    IF (rLactic_gL < 0.0) OR (rLactic_gL > 50.0) THEN
        RETURN;                            // 乳酸越界
    END_IF;
    rResid_pct := rLactic_gL / rSlurry_gL * 100.0;   // 占淀粉质量比
    bOk := TRUE;""",
      py="rLactic_gL/rSlurry_gL*100.0",
      vec=dict(rLactic_gL=1.2, rSlurry_gL=1000.0),
      tags=["食品", "淀粉", "乳酸", "残酸"], sid="VS-STARCH-LAC-01",
      boundary=["淀粉乳浓度越 (0,800] g/L、乳酸越 [0,50] g/L 返回 0 且 ok=FALSE",
                "以淀粉乳浓度计；折干基须除以干物质含量，否则残酸读数偏低 30% 以上"],
      example="rR := FC_DL_StarchLactateResidualCalc(1.2, 1000.0, rOut, bOk);"),

    Q("FC_DL_MilkHomogenIndexCalc", "DL_Process", "牛乳均质指数",
      ["均质指数 = (上层脂肪 − 下层脂肪) / 总脂肪 × 100。",
       "均质指数 ≤3 为好，>10 出现稀奶油上浮，是均质阀压力与二级阀配比的验收判据。"],
      [("rFatTop_pct", "REAL", "上层脂肪 %"), ("rFatBottom_pct", "REAL", "下层脂肪 %"),
       ("rFatTotal_pct", "REAL", "总脂肪 %")],
      [("rIndex_pct", "REAL", "均质指数 %"), ("bOk", "BOOL", "数据有效")],
      """    rIndex_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rFatTotal_pct <= 0.0) OR (rFatTotal_pct > 20.0) THEN
        RETURN;                            // 总脂肪越界
    END_IF;
    IF (rFatTop_pct < 0.0) OR (rFatBottom_pct < 0.0) THEN
        RETURN;                            // 分层脂肪为负
    END_IF;
    rIndex_pct := (rFatTop_pct - rFatBottom_pct) / rFatTotal_pct * 100.0;   // 分层差/总脂肪
    bOk := TRUE;""",
      py="(rFatTop_pct-rFatBottom_pct)/rFatTotal_pct*100.0",
      vec=dict(rFatTop_pct=3.6, rFatBottom_pct=3.3, rFatTotal_pct=3.5),
      tags=["食品", "乳品", "均质", "脂肪"], sid="VS-MILK-HOM-01",
      boundary=["总脂肪越 (0,20] %、分层脂肪为负返回 0 且 ok=FALSE",
                "取 48 h 静置后上下层样品；取样高度不同会引入 1~2 点偏差，须按标准取样器"],
      example="rI := FC_DL_MilkHomogenIndexCalc(3.6, 3.3, 3.5, rOut, bOk);"),

    Q("FC_DL_CannedFoodFValueCalc", "DL_Process", "罐头杀菌 F0 值",
      ["F0 = Δt × 10^((T − 121.1) / z)，z 取 10 ℃（肉毒杆菌），Δt 为保温时间 min。",
       "F0 ≥ 3.0 min 是低酸罐头的安全底线，靠降温段累积的部分须另段累加。"],
      [("rT_C", "REAL", "杀菌温度 ℃"), ("rDt_min", "REAL", "该温度段持续时间 min"),
       ("rZ_C", "REAL", "z 值 ℃")],
      [("rF0_min", "REAL", "F0 值 min"), ("bOk", "BOOL", "判据有效")],
      """    rF0_min := 0.0;                        // 默认安全出口
    bOk := FALSE;
    IF (rT_C < 100.0) OR (rT_C > 140.0) THEN
        RETURN;                            // 温度越界：非杀菌段
    END_IF;
    IF (rDt_min <= 0.0) OR (rDt_min > 300.0) THEN
        RETURN;                            // 时间越界
    END_IF;
    IF (rZ_C <= 0.0) OR (rZ_C > 20.0) THEN
        RETURN;                            // z 值越界
    END_IF;
    rF0_min := rDt_min * EXPT(10.0, (rT_C - 121.1) / rZ_C);   // 致死率累积
    bOk := (rF0_min >= 3.0);               // 3 min 为低酸罐头底线
""",
      py="rDt_min*10.0**((rT_C-121.1)/rZ_C)",
      vec=dict(rT_C=121.1, rDt_min=12.0, rZ_C=10.0),
      tags=["食品", "罐头", "杀菌", "F0"], sid="VS-CAN-F0-01",
      boundary=["温度越 [100,140] ℃、时间越 (0,300] min、z 值越 (0,20] 返回 0 且 ok=FALSE",
                "单段计算；整条杀菌曲线须按段离散累加，本件给出单段致死率"],
      example="rF := FC_DL_CannedFoodFValueCalc(121.1, 12.0, 10.0, rOut, bOk);"),

    Q("FC_DL_AmmoniaLoopH2N2RatioCalc", "DL_Process", "合成氨循环气氢氮比",
      ["氢氮比 = H2 摩尔分数 / N2 摩尔分数；最优 2.8~3.0（化学计量 3.0）。",
       "氢氮比偏离 3.0 会降低单程转化率，且过高使循环气热容增大、触媒层温难控。"],
      [("rH2_pct", "REAL", "H2 摩尔分数 %"), ("rN2_pct", "REAL", "N2 摩尔分数 %")],
      [("rRatio", "REAL", "氢氮比"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rN2_pct <= 0.0) OR (rN2_pct > 50.0) THEN
        RETURN;                            // 氮气分数越界：色谱未出峰或取样空
    END_IF;
    IF (rH2_pct <= 0.0) OR (rH2_pct > 90.0) THEN
        RETURN;                            // 氢气分数越界
    END_IF;
    rRatio := rH2_pct / rN2_pct;           // 摩尔分数比即摩尔比
    bOk := TRUE;""",
      py="rH2_pct/rN2_pct",
      vec=dict(rH2_pct=72.0, rN2_pct=24.0),
      tags=["化工", "合成氨", "氢氮比", "循环气"], sid="VS-NH3-HN-01",
      boundary=["氮气越 (0,50]、氢气越 (0,90] % 返回 0 且 ok=FALSE",
                "只计 H2 与 N2，惰性气不参与比值；若含氩 10% 以上，实际有效氢氮比会高于读数"],
      example="rR := FC_DL_AmmoniaLoopH2N2RatioCalc(72.0, 24.0, rOut, bOk);"),

    Q("FC_DL_UreaMeltConcentrationCalc", "DL_Process", "熔融尿素浓度",
      ["浓度 % = 尿素质量 / (尿素质量 + 水质量) × 100。",
       "造粒前熔融尿液须 ≥99.5%，水分每高 0.5% 使造粒粘结与粉尘量显著上升。"],
      [("rUrea_kg", "REAL", "尿素质量 kg"), ("rWater_kg", "REAL", "水质量 kg")],
      [("rConc_pct", "REAL", "熔融尿素浓度 %"), ("bOk", "BOOL", "数据有效")],
      """    rConc_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rUrea_kg <= 0.0) OR (rUrea_kg > 200000.0) THEN
        RETURN;                            // 尿素量越界
    END_IF;
    IF (rWater_kg < 0.0) OR (rWater_kg > 20000.0) THEN
        RETURN;                            // 水量越界
    END_IF;
    rConc_pct := rUrea_kg / (rUrea_kg + rWater_kg) * 100.0;   // 质量分数
    bOk := TRUE;""",
      py="rUrea_kg/(rUrea_kg+rWater_kg)*100.0",
      vec=dict(rUrea_kg=99500.0, rWater_kg=500.0),
      tags=["化工", "尿素", "熔融", "造粒"], sid="VS-UREA-MELT-01",
      boundary=["尿素量越 (0,2e5] kg、水量越 [0,2e4] kg 返回 0 且 ok=FALSE",
                "按质量分数；缩二脲与游离氨计入杂质而非水，否则浓度虚低 0.2~0.4 点"],
      example="rC := FC_DL_UreaMeltConcentrationCalc(99500.0, 500.0, rOut, bOk);"),

    Q("FC_DL_SimThermalLagModelCalc", "DL_Process", "一阶热滞后仿真模型",
      ["一阶惯性离散：y(k) = y0 + (u − y0) × (1 − e^(−Δt/τ))。",
       "用于在虚拟工况下验证温度回路的滞后补偿量，τ 取实测阶跃响应的 63.2% 时间。"],
      [("rU", "REAL", "输入温度（阶跃后稳态）℃"), ("rY0", "REAL", "初始温度 ℃"),
       ("rTau_s", "REAL", "时间常数 s"), ("rDt_s", "REAL", "采样周期 s")],
      [("rY", "REAL", "本周期末温度 ℃"), ("bOk", "BOOL", "模型有效")],
      """    rY := 0.0;                             // 默认安全出口
    bOk := FALSE;
    IF (rTau_s <= 0.0) OR (rTau_s > 100000.0) THEN
        RETURN;                            // 时间常数越界
    END_IF;
    IF (rDt_s <= 0.0) OR (rDt_s > 10000.0) THEN
        RETURN;                            // 采样周期越界
    END_IF;
    IF (rDt_s > 5.0 * rTau_s) THEN
        bOk := FALSE;                      // 步长过大，显式离散失真
        RETURN;
    END_IF;
    rY := rY0 + (rU - rY0) * (1.0 - EXP(-rDt_s / rTau_s));   // 解析解单步
    bOk := TRUE;""",
      py="rY0+(rU-rY0)*(1.0-math.exp(-rDt_s/rTau_s))",
      vec=dict(rU=80.0, rY0=20.0, rTau_s=60.0, rDt_s=10.0),
      tags=["sim", "model", "热滞后", "一阶惯性"], sid="VS-SIM-THERM-01",
      boundary=["时间常数越 (0,1e5] s、采样周期越 (0,1e4] s 返回 0 且 ok=FALSE；Δt>5τ 置 ok=FALSE",
                "显式一阶离散；Δt/τ>0.5 时与连续解偏差超 5%，须改用指数矩阵离散"],
      example="rY := FC_DL_SimThermalLagModelCalc(80.0, 20.0, 60.0, 10.0, rOut, bOk);"),

    Q("FC_DL_SimEncoderNoiseModelCalc", "DL_Process", "编码器量化噪声仿真",
      ["量化台阶 = 360° / 2^n；等效噪声幅值取台阶的一半，即 ±LSB/2。",
       "用于在虚拟调试中注入编码器噪声，验证速度环对量化抖动的抑制能力。"],
      [("rBits", "REAL", "编码器位数 n"), ("rNoiseFactor", "REAL", "噪声放大系数")],
      [("rLsb_deg", "REAL", "量化台阶 °"), ("rNoise_deg", "REAL", "噪声幅值 °"),
       ("bOk", "BOOL", "模型有效")],
      """    rLsb_deg := 0.0;                       // 默认安全出口
    rNoise_deg := 0.0;
    bOk := FALSE;
    IF (rBits < 8.0) OR (rBits > 24.0) THEN
        RETURN;                            // 位数越界
    END_IF;
    IF (rNoiseFactor <= 0.0) OR (rNoiseFactor > 10.0) THEN
        RETURN;                            // 放大系数越界
    END_IF;
    rLsb_deg := 360.0 / EXPT(2.0, rBits);  // 台阶
    rNoise_deg := rLsb_deg * 0.5 * rNoiseFactor;   // 半台阶×系数
    bOk := TRUE;""",
      py="360.0/2.0**rBits*0.5*rNoiseFactor",
      vec=dict(rBits=17.0, rNoiseFactor=1.0),
      tags=["sim", "model", "编码器", "量化"], sid="VS-SIM-ENC-01",
      boundary=["位数越 [8,24]、系数越 (0,10] 返回 0 且 ok=FALSE",
                "按均匀量化噪声；实际还含细分插值误差与安装偏心，偏心误差可达台阶的 50 倍"],
      example="rL := FC_DL_SimEncoderNoiseModelCalc(17.0, 1.0, rOut, bOk);"),

    Q("FC_DL_SimLoadTorqueProfileCalc", "DL_Process", "风机泵类负载转矩仿真",
      ["负载转矩 = 恒转矩项 + 平方转矩项 × (n/n0)²，用于虚拟负载曲线注入。",
       "平方转矩特性是离心泵与风机的典型负载，直接决定变频器加速时间与过流裕度。"],
      [("rTconst_Nm", "REAL", "恒转矩分量 N·m"), ("rTquad_Nm", "REAL", "额定点平方分量 N·m"),
       ("rN_rpm", "REAL", "当前转速 rpm"), ("rN0_rpm", "REAL", "额定转速 rpm")],
      [("rTload_Nm", "REAL", "负载转矩 N·m"), ("bOk", "BOOL", "模型有效")],
      """    rTload_Nm := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rN0_rpm <= 0.0) OR (rN0_rpm > 20000.0) THEN
        RETURN;                            // 额定转速越界
    END_IF;
    IF (rN_rpm < 0.0) OR (rN_rpm > 2.0 * rN0_rpm) THEN
        RETURN;                            // 当前转速越界
    END_IF;
    IF (rTconst_Nm < 0.0) OR (rTconst_Nm > 100000.0) THEN
        RETURN;                            // 恒转矩越界
    END_IF;
    IF (rTquad_Nm < 0.0) OR (rTquad_Nm > 100000.0) THEN
        RETURN;                            // 平方分量越界
    END_IF;
    rTload_Nm := rTconst_Nm + rTquad_Nm * EXPT(rN_rpm / rN0_rpm, 2.0);   // 两项叠加
    bOk := TRUE;""",
      py="rTconst_Nm+rTquad_Nm*(rN_rpm/rN0_rpm)**2.0",
      vec=dict(rTconst_Nm=20.0, rTquad_Nm=180.0, rN_rpm=1200.0, rN0_rpm=1480.0),
      tags=["sim", "model", "负载", "转矩"], sid="VS-SIM-LOAD-01",
      boundary=["额定转速越 (0,2e4] rpm、当前转速越界、转矩分量为负或超 1e5 返回 0 且 ok=FALSE",
                "稳态负载模型；启动瞬间的惯性转矩 J·dω/dt 须另项叠加，本件不含"],
      example="rT := FC_DL_SimLoadTorqueProfileCalc(20.0, 180.0, 1200.0, 1480.0, rOut, bOk);"),

    Q("FC_DL_SimDeadTimeTransportCalc", "DL_Process", "纯滞后传输步数仿真",
      ["滞后步数 = CEIL(τ_d / Δt)；滞后容积 = 步数 × 单步流量。",
       "长皮带与管道输送的纯滞后是控制振荡主因，虚拟调试须按步数建延迟队列。"],
      [("rTd_s", "REAL", "纯滞后时间 s"), ("rDt_s", "REAL", "采样周期 s"),
       ("rFlow_m3h", "REAL", "流量 m³/h")],
      [("iSteps", "DINT", "滞后步数"), ("rVolume_m3", "REAL", "滞后容积 m³"),
       ("bOk", "BOOL", "模型有效")],
      """    iSteps := 0;                           // 默认安全出口
    rVolume_m3 := 0.0;
    bOk := FALSE;
    IF (rDt_s <= 0.0) OR (rDt_s > 100.0) THEN
        RETURN;                            // 采样周期越界
    END_IF;
    IF (rTd_s < 0.0) OR (rTd_s > 10000.0) THEN
        RETURN;                            // 滞后时间越界
    END_IF;
    IF (rFlow_m3h < 0.0) OR (rFlow_m3h > 10000.0) THEN
        RETURN;                            // 流量越界
    END_IF;
    iSteps := DINT_TO_INT(CEIL(rTd_s / rDt_s));
    rVolume_m3 := rFlow_m3h / 3600.0 * rTd_s;   // 流量×时间
    bOk := TRUE;""",
      py="rFlow_m3h/3600.0*rTd_s",
      vec=dict(rTd_s=45.0, rDt_s=2.0, rFlow_m3h=360.0),
      tags=["sim", "model", "纯滞后", "延迟"], sid="VS-SIM-DEAD-01",
      boundary=["采样周期越 (0,100] s、滞后越 [0,1e4] s、流量越界返回 0 且 ok=FALSE",
                "滞后容积取标称流量；变流量工况须按累积流量法建队列，否则容积随负荷漂移"],
      example="iN := FC_DL_SimDeadTimeTransportCalc(45.0, 2.0, 360.0, iSt, rV, bOk);"),

    Q("FC_DL_SimSensorDriftModelCalc", "DL_Process", "传感器漂移仿真模型",
      ["漂移量 = 漂移率 × 运行时长；超量程 2% 判需校准。",
       "用于虚拟验证校准周期设定是否合理，漂移率按厂家长期稳定性指标取值。"],
      [("rDriftRate_pcth", "REAL", "漂移率 %/1000h"), ("rHours", "REAL", "累计运行 h"),
       ("rSpan", "REAL", "量程")],
      [("rDrift_pct", "REAL", "累计漂移 %FS"), ("rDriftVal", "REAL", "漂移量（工程量）"),
       ("bOk", "BOOL", "需校准")],
      """    rDrift_pct := 0.0;                     // 默认安全出口
    rDriftVal := 0.0;
    bOk := FALSE;
    IF (rDriftRate_pcth < 0.0) OR (rDriftRate_pcth > 5.0) THEN
        RETURN;                            // 漂移率越界
    END_IF;
    IF (rHours < 0.0) OR (rHours > 200000.0) THEN
        RETURN;                            // 运行时长越界
    END_IF;
    IF (rSpan <= 0.0) OR (rSpan > 100000.0) THEN
        RETURN;                            // 量程越界
    END_IF;
    rDrift_pct := rDriftRate_pcth * rHours / 1000.0;   // 每 1000 h 的漂移率
    rDriftVal := rDrift_pct / 100.0 * rSpan;           // 折算工程量
    bOk := (rDrift_pct >= 2.0);            // 2%FS 触发校准
""",
      py="rDriftRate_pcth*rHours/1000.0",
      vec=dict(rDriftRate_pcth=0.2, rHours=12000.0, rSpan=100.0),
      tags=["sim", "model", "漂移", "校准"], sid="VS-SIM-DRIFT-01",
      boundary=["漂移率越 [0,5]、时长越 [0,2e5] h、量程越 (0,1e5] 返回 0 且 ok=FALSE",
                "线性漂移模型；实际漂移含温循与过压突跳，突跳型失效须用统计模型另算"],
      example="rD := FC_DL_SimSensorDriftModelCalc(0.2, 12000.0, 100.0, rP, rV, bOk);"),

    Q("FC_DL_SimConveyorSurgeModelCalc", "DL_Process", "输送机涌料仿真",
      ["缓冲存量 = 上周期存量 + (进料 − 出料) × Δt；超缓冲容量判堵料。",
       "用于虚拟验证缓冲仓容量与上游停机响应时间是否匹配，避免溢料停机。"],
      [("rStock0_t", "REAL", "上周期存量 t"), ("rInFlow_th", "REAL", "进料 t/h"),
       ("rOutFlow_th", "REAL", "出料 t/h"), ("rDt_h", "REAL", "步长 h"),
       ("rCap_t", "REAL", "缓冲容量 t")],
      [("rStock_t", "REAL", "本周期存量 t"), ("bOk", "BOOL", "未溢料")],
      """    rStock_t := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rStock0_t < 0.0) OR (rStock0_t > 100000.0) THEN
        RETURN;                            // 存量越界
    END_IF;
    IF (rCap_t <= 0.0) OR (rCap_t > 100000.0) THEN
        RETURN;                            // 容量越界
    END_IF;
    IF (rDt_h <= 0.0) OR (rDt_h > 8.0) THEN
        RETURN;                            // 步长越界
    END_IF;
    rStock_t := rStock0_t + (rInFlow_th - rOutFlow_th) * rDt_h;   // 质量平衡
    IF rStock_t < 0.0 THEN
        rStock_t := 0.0;                   // 空仓不下穿
    END_IF;
    bOk := (rStock_t <= rCap_t);           // 超容量判溢料
""",
      py="max(0.0, rStock0_t+(rInFlow_th-rOutFlow_th)*rDt_h)",
      vec=dict(rStock0_t=50.0, rInFlow_th=120.0, rOutFlow_th=100.0, rDt_h=1.0, rCap_t=200.0),
      tags=["sim", "model", "涌料", "缓冲仓"], sid="VS-SIM-SURGE-01",
      boundary=["存量越 [0,1e5] t、容量越 (0,1e5] t、步长越 (0,8] h 返回 0 且 ok=FALSE",
                "存量负值截零表示空仓；超容量只置 ok=FALSE，不回写溢出量（溢出即停机事件）"],
      example="rS := FC_DL_SimConveyorSurgeModelCalc(50.0, 120.0, 100.0, 1.0, 200.0, rOut, bOk);"),

    Q("FC_DL_RollerConveyorLineRateCalc", "DL_Device", "辊道输送线速",
      ["线速 m/min = π × 辊径 mm × 转速 rpm / 1000。",
       "线速与工艺节拍直接耦合，辊径磨损 2 mm 即造成 1% 的节拍漂移，须定期复算。"],
      [("rDia_mm", "REAL", "辊筒直径 mm"), ("rRpm", "REAL", "辊筒转速 rpm")],
      [("rSpeed_mpm", "REAL", "线速 m/min"), ("bOk", "BOOL", "数据有效")],
      """    rSpeed_mpm := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rDia_mm <= 0.0) OR (rDia_mm > 500.0) THEN
        RETURN;                            // 辊径越界
    END_IF;
    IF (rRpm < 0.0) OR (rRpm > 2000.0) THEN
        RETURN;                            // 转速越界
    END_IF;
    rSpeed_mpm := 3.14159265 * rDia_mm * rRpm / 1000.0;   // 周长×转速
    bOk := TRUE;""",
      py="3.14159265*rDia_mm*rRpm/1000.0",
      vec=dict(rDia_mm=80.0, rRpm=60.0),
      tags=["conveyor", "roller", "line", "线速"], sid="VS-CONV-SPEED-01",
      boundary=["辊径越 (0,500] mm、转速越 [0,2000] rpm 返回 0 且 ok=FALSE",
                "按辊面线速；链传动输送须乘链轮节圆比，直接套用会高估 4~9%"],
      example="rV := FC_DL_RollerConveyorLineRateCalc(80.0, 60.0, rOut, bOk);"),

    Q("FC_DL_ScrewFeederCapacityCalc", "DL_Device", "螺旋给料机输送能力",
      ["Q = 47 × (D² − d²) × P × n × ψ × ρ（t/h），D/d 为螺旋外/内径 m，P 螺距 m，n 转速 rpm。",
       "填充系数 ψ 取 0.25~0.45，物料磨琢性大时须下调，否则堵料与螺旋磨损同时上升。"],
      [("rD_m", "REAL", "螺旋外径 m"), ("rDshaft_m", "REAL", "螺旋轴径 m"),
       ("rPitch_m", "REAL", "螺距 m"), ("rRpm", "REAL", "转速 rpm"),
       ("rPsi", "REAL", "填充系数"), ("rRho_tm3", "REAL", "堆积密度 t/m³")],
      [("rQ_th", "REAL", "输送能力 t/h"), ("bOk", "BOOL", "数据有效")],
      """    rQ_th := 0.0;                          // 默认安全出口
    bOk := FALSE;
    IF (rD_m <= 0.0) OR (rD_m > 1.0) THEN
        RETURN;                            // 外径越界
    END_IF;
    IF (rDshaft_m < 0.0) OR (rDshaft_m >= rD_m) THEN
        RETURN;                            // 轴径非法
    END_IF;
    IF (rPitch_m <= 0.0) OR (rPitch_m > 1.0) THEN
        RETURN;                            // 螺距越界
    END_IF;
    IF (rRpm < 0.0) OR (rRpm > 300.0) THEN
        RETURN;                            // 转速越界
    END_IF;
    IF (rPsi <= 0.0) OR (rPsi > 1.0) THEN
        RETURN;                            // 填充系数越界
    END_IF;
    IF (rRho_tm3 <= 0.0) OR (rRho_tm3 > 5.0) THEN
        RETURN;                            // 密度越界
    END_IF;
    rQ_th := 47.0 * (rD_m * rD_m - rDshaft_m * rDshaft_m) * rPitch_m * rRpm * rPsi * rRho_tm3;
    bOk := TRUE;                           // 47 = 60×π/4，单位归一系数
""",
      py="47.0*(rD_m*rD_m-rDshaft_m*rDshaft_m)*rPitch_m*rRpm*rPsi*rRho_tm3",
      vec=dict(rD_m=0.3, rDshaft_m=0.08, rPitch_m=0.25, rRpm=60.0, rPsi=0.35, rRho_tm3=0.8),
      tags=["feeder", "screw", "capacity", "给料"], sid="VS-SCR-CAP-01",
      boundary=["外径越 (0,1] m、轴径大于等于外径、螺距越 (0,1] m、转速越 [0,300] rpm、ψ 越 (0,1]、密度越 (0,5] t/m³ 返回 0 且 ok=FALSE",
                "水平螺旋口径；倾斜布置须乘倾角系数（15° 取 0.85），垂直螺旋另用公式"],
      example="rQ := FC_DL_ScrewFeederCapacityCalc(0.3, 0.08, 0.25, 60.0, 0.35, 0.8, rOut, bOk);"),

    Q("FC_DL_PneumaticConveyingAirRatioCalc", "DL_Device", "气力输送气料比",
      ["气料比 = 空气质量流量 / 物料质量流量（kg/kg）。",
       "稀相输送气料比 1~15，浓相 20~100；比值选错会出现沉降堵管或物料破碎。"],
      [("rAir_kgmin", "REAL", "空气质量流量 kg/min"), ("rSolid_kgmin", "REAL", "物料质量流量 kg/min")],
      [("rRatio", "REAL", "气料比 kg/kg"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rSolid_kgmin <= 0.0) OR (rSolid_kgmin > 5000.0) THEN
        RETURN;                            // 物料流量为零：给料机停转
    END_IF;
    IF (rAir_kgmin < 0.0) OR (rAir_kgmin > 5000.0) THEN
        RETURN;                            // 风量越界
    END_IF;
    rRatio := rAir_kgmin / rSolid_kgmin;   // 气/料
    bOk := TRUE;""",
      py="rAir_kgmin/rSolid_kgmin",
      vec=dict(rAir_kgmin=180.0, rSolid_kgmin=120.0),
      tags=["pneumatic", "conveying", "air", "气力输送"], sid="VS-PNEU-RATIO-01",
      boundary=["物料流量越 (0,5000] kg/min、风量越 [0,5000] kg/min 返回 0 且 ok=FALSE",
                "质量比口径；工程上常用体积比（m³/kg），须乘空气密度 1.2 kg/m³ 换算"],
      example="rR := FC_DL_PneumaticConveyingAirRatioCalc(180.0, 120.0, rOut, bOk);"),

    Q("FC_DL_VibratingScreenCapacityCalc", "DL_Device", "振动筛处理能力",
      ["Q = A × q × K1 × K2（t/h），A 筛面 m²，q 单位面积处理能力 t/(m²·h)。",
       "K1 为物料松散系数、K2 为筛分效率系数，两层筛叠加时总面积按层数折算 0.85。"],
      [("rArea_m2", "REAL", "筛面面积 m²"), ("rQ0_tm2h", "REAL", "单位面积能力 t/(m²·h)"),
       ("rK1", "REAL", "物料松散系数"), ("rK2", "REAL", "筛分效率系数")],
      [("rQ_th", "REAL", "处理能力 t/h"), ("bOk", "BOOL", "数据有效")],
      """    rQ_th := 0.0;                          // 默认安全出口
    bOk := FALSE;
    IF (rArea_m2 <= 0.0) OR (rArea_m2 > 50.0) THEN
        RETURN;                            // 面积越界
    END_IF;
    IF (rQ0_tm2h <= 0.0) OR (rQ0_tm2h > 200.0) THEN
        RETURN;                            // 单位能力越界
    END_IF;
    IF (rK1 <= 0.0) OR (rK1 > 2.0) THEN
        RETURN;                            // 松散系数越界
    END_IF;
    IF (rK2 <= 0.0) OR (rK2 > 1.5) THEN
        RETURN;                            // 效率系数越界
    END_IF;
    rQ_th := rArea_m2 * rQ0_tm2h * rK1 * rK2;   // 面积×单位能力×双系数
    bOk := TRUE;""",
      py="rArea_m2*rQ0_tm2h*rK1*rK2",
      vec=dict(rArea_m2=4.0, rQ0_tm2h=25.0, rK1=0.9, rK2=0.85),
      tags=["screen", "vibrating", "capacity", "筛分"], sid="VS-SCRN-CAP-01",
      boundary=["面积越 (0,50] m²、单位能力越 (0,200] t/(m²·h)、系数越界返回 0 且 ok=FALSE",
                "按单层筛面；多层筛总面积按 0.85 折算，湿筛须再乘 0.7~0.8 的含水修正"],
      example="rQ := FC_DL_VibratingScreenCapacityCalc(4.0, 25.0, 0.9, 0.85, rOut, bOk);"),
]
