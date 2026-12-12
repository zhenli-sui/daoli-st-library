# -*- coding: utf-8 -*-
"""R180 班3 · E1 包：行业工艺件（冶金/化工/建材/环保）24 件"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_CopperElectrowinningCurrentEffCalc", "DL_Process", "铜电解电流效率",
      ["电流效率 η = 实际析出铜量 / 理论析出量 × 100；铜电化当量 1.1852 g/(A·h)。",
       "η 掉到 90% 以下先查短路与阳极钝化，是电解车间第一经济指标。"],
      [("rI_A", "REAL", "系列电流 A"), ("rT_h", "REAL", "通电时间 h"),
       ("rMass_act_kg", "REAL", "实际析出铜量 kg")],
      [("rEff_pct", "REAL", "电流效率 %"), ("bOk", "BOOL", "数据有效")],
      """    rEff_pct := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rI_A <= 0.0) OR (rT_h <= 0.0) THEN
        RETURN;                            // 电流或时间非正：整流器数据缺失
    END_IF;
    IF rMass_act_kg < 0.0 THEN
        RETURN;                            // 负产量：计量仪表反号
    END_IF;
    rEff_pct := 100000.0 * rMass_act_kg / (1.1852 * rI_A * rT_h);   // 效率
    IF rEff_pct > 110.0 THEN
        rEff_pct := 0.0;                   // 超 110% 物理不可能：判计量错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100000.0*rMass_act_kg/(1.1852*rI_A*rT_h)",
      vec=dict(rI_A=20000.0, rT_h=24.0, rMass_act_kg=540.4),
      tags=["冶金", "铜电解", "电流效率"], sid="VS-CU-EW-01",
      boundary=["电流或时间为零、产量为负返回 0 且 ok=FALSE",
                "超 110% 视为计量错并强制清零，不做软钳位（钳位会掩盖称重故障）"],
      example="rEff := FC_DL_CopperElectrowinningCurrentEffCalc(20000.0, 24.0, 540.4, rOut, bOk);"),

    Q("FC_DL_ZincRoastAcidBalanceCalc", "DL_Process", "锌焙烧制酸产量平衡",
      ["硫酸产量 = 入炉硫量 × 脱硫率 × 转化率 × 98/32（t/d）。",
       "用来校核制酸系统与焙烧炉的硫平衡，偏差大说明硫在尘或渣中损失。"],
      [("rS_tpd", "REAL", "入炉总硫 t/d"), ("rDesul_pct", "REAL", "脱硫率 %"),
       ("rConv_pct", "REAL", "SO2 转化率 %")],
      [("rH2SO4_tpd", "REAL", "硫酸产量 t/d"), ("bOk", "BOOL", "数据有效")],
      """    rH2SO4_tpd := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rS_tpd <= 0.0 THEN
        RETURN;                            // 无入炉硫：配料单缺失
    END_IF;
    IF (rDesul_pct <= 0.0) OR (rDesul_pct > 100.0) THEN
        RETURN;                            // 脱硫率越界
    END_IF;
    IF (rConv_pct <= 0.0) OR (rConv_pct > 100.0) THEN
        RETURN;                            // 转化率越界：触媒失效或分析错
    END_IF;
    rH2SO4_tpd := rS_tpd * (rDesul_pct / 100.0) * (rConv_pct / 100.0) * 98.0 / 32.0;   // 产酸
    bOk := TRUE;""",
      py="rS_tpd*(rDesul_pct/100.0)*(rConv_pct/100.0)*98.0/32.0",
      vec=dict(rS_tpd=200.0, rDesul_pct=96.0, rConv_pct=99.5),
      tags=["冶金", "锌焙烧", "酸平衡"], sid="VS-ZN-ROAST-01",
      boundary=["脱硫率或转化率越 (0,100] 返回 0 且 ok=FALSE",
                "只算硫→硫酸主链：未计入烟气 SO2 逃逸与酸雾损失，实际产量略低"],
      example="rAcid := FC_DL_ZincRoastAcidBalanceCalc(200.0, 96.0, 99.5, rOut, bOk);"),

    Q("FC_DL_RareEarthExtractionStageCalc", "DL_Process", "稀土萃取理论级数",
      ["Kremser 方程反解级数：N = ln((E−f)/(1−f))/ln(E) − 1，E 萃取比、f 目标回收率。",
       "级数是萃取槽段数的设计基准，级数不足直接表现为出口水相超标。"],
      [("rE", "REAL", "萃取比 E（有机相/水相分配）"), ("rFrac", "REAL", "目标回收率 0~1")],
      [("rStages", "REAL", "理论级数（向上取整使用）"), ("bOk", "BOOL", "数据有效")],
      """    rStages := 0.0;                        // 默认出口
    bOk := FALSE;
    IF rE <= 1.0 THEN
        RETURN;                            // 萃取比不大于 1：无法富集
    END_IF;
    IF (rFrac <= 0.0) OR (rFrac >= 1.0) THEN
        RETURN;                            // 回收率越界：100% 需无穷级
    END_IF;
    IF (rE - rFrac) <= 0.0 THEN
        RETURN;                            // 分子非正：参数组合不可达
    END_IF;
    rStages := LN((rE - rFrac) / (1.0 - rFrac)) / LN(rE) - 1.0;   // Kremser 反解
    IF rStages < 0.0 THEN
        rStages := 0.0;                    // 单级已达标
    END_IF;
    bOk := TRUE;""",
      py="math.log((rE-rFrac)/(1.0-rFrac))/math.log(rE)-1.0",
      vec=dict(rE=3.0, rFrac=0.99),
      tags=["冶金", "稀土", "萃取级数"], sid="VS-RE-EXT-01",
      boundary=["萃取比 ≤1、回收率越 [0,1) 或分子非正返回 0 且 ok=FALSE",
                "理论级数不含级效率，工程段数须按级效率 85~90% 再放大 10~20%"],
      example="rN := FC_DL_RareEarthExtractionStageCalc(3.0, 0.99, rOut, bOk);"),

    Q("FC_DL_GoldCyanideLeachRateCalc", "DL_Process", "氰化浸出率",
      ["浸出率 η = (1 − 尾渣品位 × 尾渣率 / 原矿品位) × 100。",
       "η 是氰化厂金属平衡的核心，渣率取错会把 η 算虚高。"],
      [("rHead_g_t", "REAL", "原矿品位 g/t"), ("rTail_g_t", "REAL", "尾渣品位 g/t"),
       ("rTailRatio", "REAL", "尾渣率（渣/矿，质量比）")],
      [("rLeach_pct", "REAL", "浸出率 %"), ("bOk", "BOOL", "数据有效")],
      """    rLeach_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF rHead_g_t <= 0.0 THEN
        RETURN;                            // 原矿品位为零：化验单缺失
    END_IF;
    IF (rTailRatio <= 0.0) OR (rTailRatio > 1.5) THEN
        RETURN;                            // 渣率越界：质量平衡表错
    END_IF;
    IF rTail_g_t < 0.0 THEN
        RETURN;                            // 负品位：化验反号
    END_IF;
    rLeach_pct := 100.0 * (1.0 - (rTail_g_t * rTailRatio) / rHead_g_t);   // 浸出率
    IF rLeach_pct < 0.0 THEN
        rLeach_pct := 0.0;                 // 尾矿高于原矿：数据不可信
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*(1.0-(rTail_g_t*rTailRatio)/rHead_g_t)",
      vec=dict(rHead_g_t=3.2, rTail_g_t=0.15, rTailRatio=0.92),
      tags=["冶金", "黄金", "氰化浸出"], sid="VS-AU-CN-01",
      boundary=["原矿品位非正、渣率越 (0,1.5] 或品位为负返回 0 且 ok=FALSE",
                "渣率必须用干基质量比；用湿渣量会把浸出率算高 5~15 个百分点"],
      example="rEta := FC_DL_GoldCyanideLeachRateCalc(3.2, 0.15, 0.92, rOut, bOk);"),

    Q("FC_DL_PolysiliconReductionYieldCalc", "DL_Process", "多晶硅还原转化率",
      ["转化率 = 沉积硅量 / (三氯氢硅进料量 × 0.2074)，0.2074 为 SiHCl3 中硅质量分数。",
       "转化率低说明还原炉温度场或配比失配，直接决定单位电耗。"],
      [("rTcsFeed_kg", "REAL", "三氯氢硅进料 kg"), ("rSiDep_kg", "REAL", "沉积硅 kg")],
      [("rYield_pct", "REAL", "还原转化率 %"), ("bOk", "BOOL", "数据有效")],
      """    rYield_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF rTcsFeed_kg <= 0.0 THEN
        RETURN;                            // 无进料：计量为零
    END_IF;
    IF rSiDep_kg < 0.0 THEN
        RETURN;                            // 负沉积量：称重反号
    END_IF;
    rYield_pct := 100.0 * rSiDep_kg / (rTcsFeed_kg * 0.2074);   // 转化率
    IF rYield_pct > 100.0 THEN
        rYield_pct := 0.0;                 // 超 100% 违反硅平衡
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*rSiDep_kg/(rTcsFeed_kg*0.2074)",
      vec=dict(rTcsFeed_kg=1000.0, rSiDep_kg=170.0),
      tags=["化工", "多晶硅", "还原收率"], sid="VS-PSI-RED-01",
      boundary=["进料非正或沉积量为负返回 0 且 ok=FALSE",
                "0.2074 为 SiHCl3 硅质量分数常数；若改用 SiH4 须换 0.8750，不可混用"],
      example="rY := FC_DL_PolysiliconReductionYieldCalc(1000.0, 170.0, rOut, bOk);"),

    Q("FC_DL_CzCrystalPullSpeedCalc", "DL_Process", "直拉单晶生长速度",
      ["v = ṁ/(ρ·A)，即质量流量除以密度与截面积；输出 mm/min。",
       "拉速是等径段的核心控制量，超速会长出细颈甚至断棱。"],
      [("rMdot_kgh", "REAL", "硅熔体质量流量 kg/h"), ("rD_mm", "REAL", "晶棒直径 mm")],
      [("rV_mmmin", "REAL", "生长速度 mm/min"), ("bOk", "BOOL", "数据有效")],
      """    rV_mmmin := 0.0;                       // 默认出口
    bOk := FALSE;
    IF rMdot_kgh <= 0.0 THEN
        RETURN;                            // 无质量流：称重或提拉数据缺失
    END_IF;
    IF (rD_mm < 50.0) OR (rD_mm > 500.0) THEN
        RETURN;                            // 直径越界：非单晶棒规格
    END_IF;
    rV_mmmin := rMdot_kgh / 60.0 / 2330.0 / (3.14159265358979 * EXPT(rD_mm / 1000.0, 2.0) / 4.0) * 1000.0;   // v
    bOk := TRUE;""",
      py="rMdot_kgh/60.0/2330.0/(math.pi*(rD_mm/1000.0)**2/4.0)*1000.0",
      vec=dict(rMdot_kgh=4.4, rD_mm=200.0),
      tags=["半导体", "单晶硅", "拉晶速度"], sid="VS-CZ-PULL-01",
      boundary=["质量流非正或直径越 [50,500] mm 返回 0 且 ok=FALSE",
                "密度取 2330 kg/m³（固态硅）；熔体密度 2530，等径段必须用固态值"],
      example="rV := FC_DL_CzCrystalPullSpeedCalc(4.4, 200.0, rOut, bOk);"),

    Q("FC_DL_BatteryRecycleLeachEffCalc", "DL_Process", "电池回收金属浸出率",
      ["浸出率 = (1 − 渣量×渣品位 / (入料量×入料品位)) × 100。",
       "锂镍钴综合回收率考核以浸出率为第一道口径，后面才乘萃取收率。"],
      [("rFeed_kg", "REAL", "入料质量 kg"), ("rFeedGrade", "REAL", "入料金属品位（质量分数）"),
       ("rResidue_kg", "REAL", "浸出渣质量 kg"), ("rResidueGrade", "REAL", "渣金属品位（质量分数）")],
      [("rLeach_pct", "REAL", "浸出率 %"), ("bOk", "BOOL", "数据有效")],
      """    rLeach_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rFeed_kg <= 0.0) OR (rFeedGrade <= 0.0) THEN
        RETURN;                            // 入料量或品位非正：配料记录缺失
    END_IF;
    IF (rResidue_kg < 0.0) OR (rResidueGrade < 0.0) THEN
        RETURN;                            // 渣量或渣品位为负：称重反号
    END_IF;
    rLeach_pct := 100.0 * (1.0 - (rResidue_kg * rResidueGrade) / (rFeed_kg * rFeedGrade));   // 浸出率
    IF rLeach_pct < 0.0 THEN
        rLeach_pct := 0.0;                 // 渣中金属多于入料：平衡错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*(1.0-(rResidue_kg*rResidueGrade)/(rFeed_kg*rFeedGrade))",
      vec=dict(rFeed_kg=100.0, rFeedGrade=0.33, rResidue_kg=40.0, rResidueGrade=0.02),
      tags=["锂电", "回收", "浸出率"], sid="VS-LIB-LEACH-01",
      boundary=["入料量或品位非正、渣量或渣品位为负返回 0 且 ok=FALSE",
                "品位须同一元素口径；混算镍钴加权品位会高估浸出率"],
      example="rEta := FC_DL_BatteryRecycleLeachEffCalc(100.0, 0.33, 40.0, 0.02, rOut, bOk);"),

    Q("FC_DL_ScrapSteelChargeRatioCalc", "DL_Process", "转炉废钢配比",
      ["由碳平衡反解废钢比 x = (C铁水 − ΔC吹氧 − C终点) / (C铁水 − C废钢)。",
       "废钢比直接决定吹氧量与终点温度，配比算错会出高温钢或终点碳不合格。"],
      [("rChm_pct", "REAL", "铁水碳 %"), ("rCscrap_pct", "REAL", "废钢碳 %"),
       ("rDec_pct", "REAL", "吹氧脱碳量 %"), ("rCend_pct", "REAL", "目标终点碳 %")],
      [("rScrapRatio", "REAL", "废钢配比 0~1"), ("bOk", "BOOL", "数据有效")],
      """    rScrapRatio := 0.0;                    // 默认出口
    bOk := FALSE;
    IF rChm_pct <= rCscrap_pct THEN
        RETURN;                            // 铁水碳不高于废钢：成分录入错
    END_IF;
    IF rDec_pct < 0.0 THEN
        RETURN;                            // 负脱碳量：吹氧记录错
    END_IF;
    rScrapRatio := (rChm_pct - rDec_pct - rCend_pct) / (rChm_pct - rCscrap_pct);   // 废钢比
    IF (rScrapRatio < 0.0) OR (rScrapRatio > 0.5) THEN
        rScrapRatio := 0.0;                // 越 [0,0.5]：热平衡不可达
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="(rChm_pct-rDec_pct-rCend_pct)/(rChm_pct-rCscrap_pct)",
      vec=dict(rChm_pct=4.5, rCscrap_pct=0.2, rDec_pct=3.7, rCend_pct=0.05),
      tags=["钢铁", "废钢", "配料比"], sid="VS-BOF-SCRAP-01",
      boundary=["铁水碳不高于废钢碳、脱碳量为负返回 0 且 ok=FALSE",
                "只按碳平衡算，未计废钢带入的氧与合金；高铁耗炉次须联热平衡复核"],
      example="rX := FC_DL_ScrapSteelChargeRatioCalc(4.5, 0.2, 3.7, 0.05, rOut, bOk);"),

    Q("FC_DL_TireCuringTimeCalc", "DL_Process", "轮胎硫化时间换算",
      ["等效硫化时间 = tref·(δ/δref)²·exp[Ea/R·(1/T − 1/Tref)]，温度用绝对温标。",
       "换模温或换规格时靠此式折算保压时间，避免欠硫或过硫。"],
      [("rTref_min", "REAL", "基准硫化时间 min"), ("rThk_mm", "REAL", "当前半制品厚度 mm"),
       ("rThkRef_mm", "REAL", "基准厚度 mm"), ("rT_C", "REAL", "当前模温 °C"),
       ("rTref_C", "REAL", "基准模温 °C"), ("rEa_kJmol", "REAL", "硫化活化能 kJ/mol")],
      [("rT_min", "REAL", "折算硫化时间 min"), ("bOk", "BOOL", "数据有效")],
      """    rT_min := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rTref_min <= 0.0) OR (rThkRef_mm <= 0.0) THEN
        RETURN;                            // 基准值非正：工艺卡缺失
    END_IF;
    IF (rThk_mm <= 0.0) OR (rT_C <= 0.0) OR (rTref_C <= 0.0) THEN
        RETURN;                            // 厚度或温度为非正
    END_IF;
    IF (rEa_kJmol < 50.0) OR (rEa_kJmol > 200.0) THEN
        RETURN;                            // 活化能越界：胶料牌号抄错
    END_IF;
    rT_min := rTref_min * EXPT(rThk_mm / rThkRef_mm, 2.0)
              * EXP(rEa_kJmol * 1000.0 / 8.314 * (1.0 / (rT_C + 273.15) - 1.0 / (rTref_C + 273.15)));   // 折算
    IF (rT_min < 0.2 * rTref_min) OR (rT_min > 5.0 * rTref_min) THEN
        rT_min := 0.0;                     // 折算超 5 倍或不足 0.2 倍：参数可疑
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rTref_min*((rThk_mm/rThkRef_mm)**2)*math.exp(rEa_kJmol*1000.0/8.314*(1.0/(rT_C+273.15)-1.0/(rTref_C+273.15)))",
      vec=dict(rTref_min=12.0, rThk_mm=10.0, rThkRef_mm=8.0, rT_C=160.0, rTref_C=151.0, rEa_kJmol=90.0),
      tags=["橡塑", "轮胎", "硫化时间"], sid="VS-TIRE-CURE-01",
      boundary=["基准值非正、厚度或温度非正、活化能越 [50,200] 返回 0 且 ok=FALSE",
                "折算超出基准 0.2~5 倍区间判参数可疑；厚度指数按单面加热取 2，双面加热应按 (δ/2)² 折算"],
      example="rT := FC_DL_TireCuringTimeCalc(12.0, 10.0, 8.0, 160.0, 151.0, 90.0, rOut, bOk);"),

    Q("FC_DL_AutoAssemblyTaktBalanceCalc", "DL_Process", "总装线节拍平衡率",
      ["平衡率 = Σ工位工时 / (工位数 × 瓶颈工时) × 100。",
       "低于 85% 说明工位负荷不均，须重排作业要素而非简单加班。"],
      [("rSumTime_s", "REAL", "各工位工时之和 s"), ("rNStations", "REAL", "工位数"),
       ("rBottle_s", "REAL", "瓶颈工位工时 s")],
      [("rBalance_pct", "REAL", "平衡率 %"), ("bOk", "BOOL", "数据有效")],
      """    rBalance_pct := 0.0;                   // 默认出口
    bOk := FALSE;
    IF (rNStations < 1.0) OR (rBottle_s <= 0.0) THEN
        RETURN;                            // 工位数或瓶颈工时非正
    END_IF;
    IF rSumTime_s <= 0.0 THEN
        RETURN;                            // 工时和为零：测时记录缺失
    END_IF;
    rBalance_pct := 100.0 * rSumTime_s / (rNStations * rBottle_s);   // 平衡率
    IF rBalance_pct > 100.0 THEN
        rBalance_pct := 0.0;               // 超 100%：瓶颈工位取错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*rSumTime_s/(rNStations*rBottle_s)",
      vec=dict(rSumTime_s=620.0, rNStations=8.0, rBottle_s=90.0),
      tags=["汽车", "总装", "节拍平衡"], sid="VS-ASSY-TAKT-01",
      boundary=["工位数小于 1、瓶颈工时或工时和非正返回 0 且 ok=FALSE",
                "瓶颈工时须取实测循环时间，用工位标准工时算会系统性偏高"],
      example="rB := FC_DL_AutoAssemblyTaktBalanceCalc(620.0, 8.0, 90.0, rOut, bOk);"),

    Q("FC_DL_FRPFilamentWindingAngleCalc", "DL_Process", "纤维缠绕螺旋角",
      ["螺旋缠绕角 α = atan(2πR / 螺距)，R 为芯模半径，输出度。",
       "角度决定环向与轴向强度配比，缠绕角偏 3° 即可使爆破压力偏离设计 8%。"],
      [("rR_mm", "REAL", "芯模半径 mm"), ("rPitch_mm", "REAL", "纱带轴向螺距 mm")],
      [("rAngle_deg", "REAL", "缠绕角 °"), ("bOk", "BOOL", "数据有效")],
      """    rAngle_deg := 0.0;                     // 默认出口
    bOk := FALSE;
    IF rR_mm <= 0.0 THEN
        RETURN;                            // 半径非正：芯模规格缺失
    END_IF;
    IF rPitch_mm <= 0.0 THEN
        RETURN;                            // 螺距非正：小车速度为零
    END_IF;
    rAngle_deg := ATAN(6.283185307179586 * rR_mm / rPitch_mm) * 180.0 / 3.14159265358979;   // 角度
    IF (rAngle_deg < 5.0) OR (rAngle_deg > 89.0) THEN
        rAngle_deg := 0.0;                 // 近环向或近纵向：非螺旋缠绕工况
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="math.degrees(math.atan(2.0*math.pi*rR_mm/rPitch_mm))",
      vec=dict(rR_mm=500.0, rPitch_mm=1000.0),
      tags=["化工", "复合材料", "缠绕角"], sid="VS-FRP-WIND-01",
      boundary=["半径或螺距非正返回 0 且 ok=FALSE；角度越 [5,89]° 判非螺旋工况",
                "用芯模外半径（含已缠层厚）；用内径会把角度算小 1~2°"],
      example="rA := FC_DL_FRPFilamentWindingAngleCalc(500.0, 1000.0, rOut, bOk);"),

    Q("FC_DL_PaperAlkaliRecoverySolidsCalc", "DL_Process", "碱回收炉固形物量",
      ["固形物量 = 产汽量 × 3.6 GJ/t ÷ (13.5 GJ/t × 锅炉效率)，单位 t/d。",
       "固形物入炉量是碱回收炉负荷的唯一合法口径，超设计值必抬温腐蚀。"],
      [("rSteam_tpd", "REAL", "产汽量 t/d"), ("rBoilerEff", "REAL", "锅炉效率 0~1")],
      [("rSolids_tpd", "REAL", "固形物入炉量 t/d"), ("bOk", "BOOL", "数据有效")],
      """    rSolids_tpd := 0.0;                    // 默认出口
    bOk := FALSE;
    IF rSteam_tpd <= 0.0 THEN
        RETURN;                            // 无产汽：流量计故障
    END_IF;
    IF (rBoilerEff <= 0.3) OR (rBoilerEff > 1.0) THEN
        RETURN;                            // 效率越界：热平衡表错
    END_IF;
    rSolids_tpd := rSteam_tpd * 3.6 / (13.5 * rBoilerEff);   // 固形物量
    bOk := TRUE;""",
      py="rSteam_tpd*3.6/(13.5*rBoilerEff)",
      vec=dict(rSteam_tpd=1000.0, rBoilerEff=0.68),
      tags=["造纸", "碱回收", "固形物"], sid="VS-PAPER-REC-01",
      boundary=["产汽非正、效率越 (0.3,1] 返回 0 且 ok=FALSE",
                "13.5 GJ/t 为黑液固形物低位热值典型值；木浆/草浆差异大时须改常数"],
      example="rS := FC_DL_PaperAlkaliRecoverySolidsCalc(1000.0, 0.68, rOut, bOk);"),

    Q("FC_DL_SaltEvaporationSteamCalc", "DL_Process", "制盐多效蒸发汽耗",
      ["单位汽耗 = 1/(效数 × 热效率) + 预热占比，kg 汽/kg 水。",
       "四效改五效的收益全在此式，效数虚报会把节能账算错一倍。"],
      [("rEffects", "REAL", "有效效数"), ("rEff", "REAL", "单效热效率 0~1"),
       ("rPreheat_ratio", "REAL", "预热汽占比 kg/kg")],
      [("rSteamRatio", "REAL", "单位汽耗 kg/kg"), ("bOk", "BOOL", "数据有效")],
      """    rSteamRatio := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rEffects < 1.0) OR (rEffects > 6.0) THEN
        RETURN;                            // 效数越界：工艺卡错
    END_IF;
    IF (rEff <= 0.5) OR (rEff > 1.0) THEN
        RETURN;                            // 热效率越界
    END_IF;
    IF (rPreheat_ratio < 0.0) OR (rPreheat_ratio > 0.5) THEN
        RETURN;                            // 预热占比越界
    END_IF;
    rSteamRatio := 1.0 / (rEffects * rEff) + rPreheat_ratio;   // 汽耗
    bOk := TRUE;""",
      py="1.0/(rEffects*rEff)+rPreheat_ratio",
      vec=dict(rEffects=3.0, rEff=0.92, rPreheat_ratio=0.06),
      tags=["化工", "制盐", "蒸发汽耗"], sid="VS-SALT-EVAP-01",
      boundary=["效数越 [1,6]、热效率越 (0.5,1]、预热占比越 [0,0.5] 返回 0 且 ok=FALSE",
                "效数按实际投用效数计；末效带蒸汽喷射器热压时须按等效效数折算"],
      example="rR := FC_DL_SaltEvaporationSteamCalc(3.0, 0.92, 0.06, rOut, bOk);"),

    Q("FC_DL_SodiumChlorateReactionHeatCalc", "DL_Process", "氯酸钠直流电耗",
      ["直流电耗 = U × 1510.6 / 电流效率，kWh/t；1510.6 由电化当量 0.662 g/(A·h) 推出。",
       "电耗占氯酸钠成本六成，槽电压每降 0.1 V 省 160 kWh/t。"],
      [("rU_V", "REAL", "槽电压 V"), ("rEff_pct", "REAL", "电流效率 %")],
      [("rKwh_t", "REAL", "直流电耗 kWh/t"), ("bOk", "BOOL", "数据有效")],
      """    rKwh_t := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rU_V < 2.0) OR (rU_V > 6.0) THEN
        RETURN;                            // 槽电压越界：整流或测量异常
    END_IF;
    IF (rEff_pct < 70.0) OR (rEff_pct > 100.0) THEN
        RETURN;                            // 电流效率越界
    END_IF;
    rKwh_t := rU_V * 1510.6 / (rEff_pct / 100.0);   // 电耗
    bOk := TRUE;""",
      py="rU_V*1510.6/(rEff_pct/100.0)",
      vec=dict(rU_V=3.1, rEff_pct=93.0),
      tags=["化工", "氯酸钠", "直流电耗"], sid="VS-NACLO3-01",
      boundary=["槽电压越 [2,6] V、电流效率越 [70,100]% 返回 0 且 ok=FALSE",
                "只算直流侧；整流效率 0.96 与槽下损失须另加交流电耗"],
      example="rE := FC_DL_SodiumChlorateReactionHeatCalc(3.1, 93.0, rOut, bOk);"),

    Q("FC_DL_YellowPhosphorusFurnaceLoadCalc", "DL_Process", "黄磷电炉负荷",
      ["负荷 P = 单位电耗 × 产量 / 1000，MW；单位电耗典型 13000~14000 kWh/t。",
       "炉变容量与电极电流的匹配基准，超负荷运行必烧电极。"],
      [("rUnit_kwh_t", "REAL", "单位电耗 kWh/t"), ("rRate_tph", "REAL", "产量 t/h")],
      [("rP_MW", "REAL", "电炉有功负荷 MW"), ("bOk", "BOOL", "数据有效")],
      """    rP_MW := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rUnit_kwh_t < 10000.0) OR (rUnit_kwh_t > 18000.0) THEN
        RETURN;                            // 单位电耗越界：统计口径错
    END_IF;
    IF rRate_tph <= 0.0 THEN
        RETURN;                            // 无产量：称重为零
    END_IF;
    rP_MW := rUnit_kwh_t * rRate_tph / 1000.0;   // 负荷
    IF rP_MW > 60.0 THEN
        rP_MW := 0.0;                      // 超 60 MW：超出单台电炉容量
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rUnit_kwh_t*rRate_tph/1000.0",
      vec=dict(rUnit_kwh_t=13500.0, rRate_tph=1.2),
      tags=["化工", "黄磷", "电炉负荷"], sid="VS-YP-FURN-01",
      boundary=["单位电耗越 [10000,18000]、产量非正返回 0 且 ok=FALSE",
                "负荷为有功；功率因数 0.85 时视在容量须再除 0.85 选炉变"],
      example="rP := FC_DL_YellowPhosphorusFurnaceLoadCalc(13500.0, 1.2, rOut, bOk);"),

    Q("FC_DL_CalciumCarbideLimeRatioCalc", "DL_Process", "电石石灰配比",
      ["石灰配比 = 0.875 × (100/CaO%) × 摩尔比，t 石灰/t 电石；0.875 为 CaC2/CaO 摩尔质量比修正。",
       "配比偏高电炉结壳、偏低发气量不足，是电石炉配料的第一参数。"],
      [("rCaO_pct", "REAL", "石灰有效 CaO %"), ("rMolarRatio", "REAL", "CaO/C 摩尔比")],
      [("rLimeRatio", "REAL", "石灰配比 t/t"), ("bOk", "BOOL", "数据有效")],
      """    rLimeRatio := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rCaO_pct < 80.0) OR (rCaO_pct > 98.0) THEN
        RETURN;                            // 有效钙越界：石灰等级错
    END_IF;
    IF (rMolarRatio < 0.9) OR (rMolarRatio > 1.15) THEN
        RETURN;                            // 摩尔比越界：配比表抄错
    END_IF;
    rLimeRatio := 0.875 * 100.0 / rCaO_pct * rMolarRatio;   // 配比
    bOk := TRUE;""",
      py="0.875*100.0/rCaO_pct*rMolarRatio",
      vec=dict(rCaO_pct=92.0, rMolarRatio=1.02),
      tags=["化工", "电石", "石灰配比"], sid="VS-CAC2-01",
      boundary=["有效钙越 [80,98]%、摩尔比越 [0.9,1.15] 返回 0 且 ok=FALSE",
                "有效钙按扣除生烧与镁后的活度计；用全钙会把配比算低 3~5%"],
      example="rR := FC_DL_CalciumCarbideLimeRatioCalc(92.0, 1.02, rOut, bOk);"),

    Q("FC_DL_CoalToMethanolO2RatioCalc", "DL_Process", "气化氧煤比",
      ["氧煤比 = 氧气流量 × 1.429 / 干煤流量，kg O2/kg 煤；1.429 为氧气标况密度。",
       "氧煤比是气化炉温度与有效气组分的直接手柄，偏离 0.05 即影响渣型。"],
      [("rO2_Nm3h", "REAL", "氧气流量 Nm³/h"), ("rCoal_kgh", "REAL", "干煤流量 kg/h")],
      [("rRatio", "REAL", "氧煤比 kg/kg"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认出口
    bOk := FALSE;
    IF rO2_Nm3h <= 0.0 THEN
        RETURN;                            // 无氧气流量：流量计故障
    END_IF;
    IF rCoal_kgh <= 0.0 THEN
        RETURN;                            // 无煤量：给煤机停
    END_IF;
    rRatio := rO2_Nm3h * 1.429 / rCoal_kgh;   // 氧煤比
    IF (rRatio < 0.5) OR (rRatio > 1.5) THEN
        rRatio := 0.0;                     // 越 [0.5,1.5]：配比失稳
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rO2_Nm3h*1.429/rCoal_kgh",
      vec=dict(rO2_Nm3h=50000.0, rCoal_kgh=80000.0),
      tags=["化工", "甲醇", "氧煤比"], sid="VS-GASIF-O2-01",
      boundary=["氧气或煤量为非正返回 0 且 ok=FALSE；比值越 [0.5,1.5] 判失稳",
                "煤量必须用干基；用收到基会因全水波动使氧煤比虚低 8~12%"],
      example="rR := FC_DL_CoalToMethanolO2RatioCalc(50000.0, 80000.0, rOut, bOk);"),

    Q("FC_DL_CokeOvenGasH2PurityCalc", "DL_Process", "焦炉煤气制氢纯度",
      ["纯度 = 产品氢 / (产品氢 + 产品杂质)，由进料氢含量、回收率与杂质脱除率联算。",
       "PSA 出口纯度跌 0.1% 通常意味着吸附剂粉化或切换阀内漏。"],
      [("rFeedH2_pct", "REAL", "原料气氢含量 %"), ("rRec_pct", "REAL", "氢回收率 %"),
       ("rRem_pct", "REAL", "杂质脱除率 %")],
      [("rPurity_pct", "REAL", "产品氢纯度 %"), ("bOk", "BOOL", "数据有效")],
      """    rPurity_pct := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rFeedH2_pct <= 0.0) OR (rFeedH2_pct >= 100.0) THEN
        RETURN;                            // 氢含量越界：色谱分析错
    END_IF;
    IF (rRec_pct <= 0.0) OR (rRec_pct > 100.0) THEN
        RETURN;                            // 回收率越界
    END_IF;
    IF (rRem_pct < 90.0) OR (rRem_pct > 100.0) THEN
        RETURN;                            // 脱除率越界：吸附塔失效
    END_IF;
    rPurity_pct := 100.0 * (rFeedH2_pct / 100.0 * rRec_pct / 100.0)
                   / ((rFeedH2_pct / 100.0 * rRec_pct / 100.0)
                      + (1.0 - rFeedH2_pct / 100.0) * (1.0 - rRem_pct / 100.0));   // 纯度
    bOk := TRUE;""",
      py="100.0*(rFeedH2_pct/100.0*rRec_pct/100.0)/((rFeedH2_pct/100.0*rRec_pct/100.0)+(1.0-rFeedH2_pct/100.0)*(1.0-rRem_pct/100.0))",
      vec=dict(rFeedH2_pct=58.0, rRec_pct=90.0, rRem_pct=99.9),
      tags=["化工", "焦化", "制氢纯度"], sid="VS-COG-H2-01",
      boundary=["氢含量越 (0,100)、回收率越 (0,100]、脱除率越 [90,100] 返回 0 且 ok=FALSE",
                "只算主体平衡；未计产品气带走氢的损失，回收率定义须与化验口径一致"],
      example="rP := FC_DL_CokeOvenGasH2PurityCalc(58.0, 90.0, 99.9, rOut, bOk);"),

    Q("FC_DL_WasteIncineratorExcessAirCalc", "DL_Process", "焚烧过量空气系数",
      ["过量空气系数 α = 21/(21 − 干烟气 O2%)，是燃烧工况最可靠的在线判据。",
       "α 低于 1.2 易生 CO 与二噁英，高于 2.0 则炉温下降、风机电耗上升。"],
      [("rO2_pct", "REAL", "干烟气氧含量 %")],
      [("rAlpha", "REAL", "过量空气系数"), ("bOk", "BOOL", "数据有效")],
      """    rAlpha := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rO2_pct < 0.0) OR (rO2_pct >= 20.0) THEN
        RETURN;                            // 氧含量越界：氧分析仪失效
    END_IF;
    rAlpha := 21.0 / (21.0 - rO2_pct);     // 过量空气系数
    IF (rAlpha < 1.0) OR (rAlpha > 3.0) THEN
        rAlpha := 0.0;                     // 越 [1,3]：不可信
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="21.0/(21.0-rO2_pct)",
      vec=dict(rO2_pct=9.0),
      tags=["环保", "焚烧", "过量空气"], sid="VS-WTE-AIR-01",
      boundary=["氧含量越 [0,20)% 返回 0 且 ok=FALSE；α 越 [1,3] 判不可信",
                "必须用干基烟气；湿基氧含量偏低，直接代入会把 α 算小 0.1~0.2"],
      example="rA := FC_DL_WasteIncineratorExcessAirCalc(9.0, rOut, bOk);"),

    Q("FC_DL_SludgeDryingHeatDemandCalc", "DL_Process", "污泥干化热耗",
      ["按干固体计：蒸水量 = w1/(1−w1) − w2/(1−w2)，热耗 = 蒸水量 × (2490 + 1.9(T−100)) kJ/kg。",
       "干化热耗是污泥处置成本的七成，含水率口径误用会把热量算高一倍。"],
      [("rW1_pct", "REAL", "进泥含水率 %"), ("rW2_pct", "REAL", "出泥含水率 %"),
       ("rT_C", "REAL", "干燥介质温度 °C")],
      [("rHeat_kJkgDS", "REAL", "单位干固体热耗 kJ/kgDS"), ("bOk", "BOOL", "数据有效")],
      """    rHeat_kJkgDS := 0.0;                   // 默认出口
    bOk := FALSE;
    IF (rW1_pct <= 0.0) OR (rW1_pct >= 100.0) THEN
        RETURN;                            // 进泥含水率越界
    END_IF;
    IF (rW2_pct < 0.0) OR (rW2_pct >= rW1_pct) THEN
        RETURN;                            // 出泥含水率不低于进泥：无干化
    END_IF;
    IF (rT_C < 60.0) OR (rT_C > 400.0) THEN
        RETURN;                            // 介质温度越界
    END_IF;
    rHeat_kJkgDS := (rW1_pct / 100.0 / (1.0 - rW1_pct / 100.0)
                     - rW2_pct / 100.0 / (1.0 - rW2_pct / 100.0)) * (2490.0 + 1.9 * (rT_C - 100.0));   // 热耗
    bOk := TRUE;""",
      py="(rW1_pct/100.0/(1.0-rW1_pct/100.0)-rW2_pct/100.0/(1.0-rW2_pct/100.0))*(2490.0+1.9*(rT_C-100.0))",
      vec=dict(rW1_pct=80.0, rW2_pct=30.0, rT_C=105.0),
      tags=["污泥", "干化", "热量需求"], sid="VS-SLUDGE-DRY-01",
      boundary=["进泥含水率越 (0,100)、出泥含水率不高于进泥、介质温度越 [60,400] 返回 0 且 ok=FALSE",
                "2490 kJ/kg 为 100 °C 汽化潜热基数；未计散热与尾气带走显热，实际热耗高 10~20%"],
      example="rQ := FC_DL_SludgeDryingHeatDemandCalc(80.0, 30.0, 105.0, rOut, bOk);"),

    Q("FC_DL_TungstenCarbideBinderRatioCalc", "DL_Process", "硬质合金钴含量换算",
      ["体积分数转质量分数：w = VCo·ρCo / (VCo·ρCo + VWC·ρWC)，ρCo 8.9、ρWC 15.7 g/cm³。",
       "牌号按质量分数标注，配粉却按体积分数投料，换算错会整批硬度不合格。"],
      [("rCoVol_pct", "REAL", "钴体积分数 %")],
      [("rCoWt_pct", "REAL", "钴质量分数 %"), ("bOk", "BOOL", "数据有效")],
      """    rCoWt_pct := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rCoVol_pct <= 0.0) OR (rCoVol_pct >= 100.0) THEN
        RETURN;                            // 体积分数越界：配比表错
    END_IF;
    rCoWt_pct := 100.0 * (rCoVol_pct * 8.9) / (rCoVol_pct * 8.9 + (100.0 - rCoVol_pct) * 15.7);   // 质量分数
    IF rCoWt_pct > 30.0 THEN
        rCoWt_pct := 0.0;                  // 超 30%：非硬质合金牌号
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*rCoVol_pct*8.9/(rCoVol_pct*8.9+(100.0-rCoVol_pct)*15.7)",
      vec=dict(rCoVol_pct=10.0),
      tags=["冶金", "硬质合金", "钴配比"], sid="VS-WC-CO-01",
      boundary=["体积分数越 (0,100) 或结果超 30% 返回 0 且 ok=FALSE",
                "两相密度按理论值；加 TaC/NbC 的牌号须改为三相加权，否则钴含量偏高"],
      example="rW := FC_DL_TungstenCarbideBinderRatioCalc(10.0, rOut, bOk);"),

    Q("FC_DL_AluminaBayerDigestionYieldCalc", "DL_Process", "氧化铝溶出率",
      ["溶出率 = (1 − 赤泥量×赤泥 A / (矿量×矿 A)) × 100，A 指 Al2O3 品位。",
       "溶出率是拜耳法碱耗与矿耗的联结点，掉 1 个百分点即多耗矿 15 kg/t。"],
      [("rBaux_tpd", "REAL", "矿石量 t/d"), ("rBauxA_pct", "REAL", "矿石 Al2O3 %"),
       ("rMud_tpd", "REAL", "赤泥量 t/d"), ("rMudA_pct", "REAL", "赤泥 Al2O3 %")],
      [("rYield_pct", "REAL", "溶出率 %"), ("bOk", "BOOL", "数据有效")],
      """    rYield_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rBaux_tpd <= 0.0) OR (rBauxA_pct <= 0.0) THEN
        RETURN;                            // 矿量或品位非正：配料记录缺失
    END_IF;
    IF (rMud_tpd < 0.0) OR (rMudA_pct < 0.0) THEN
        RETURN;                            // 赤泥量或品位为负：称重反号
    END_IF;
    rYield_pct := 100.0 * (1.0 - (rMud_tpd * rMudA_pct) / (rBaux_tpd * rBauxA_pct));   // 溶出率
    IF rYield_pct < 0.0 THEN
        rYield_pct := 0.0;                 // 赤泥带铝多于入料：平衡错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*(1.0-(rMud_tpd*rMudA_pct)/(rBaux_tpd*rBauxA_pct))",
      vec=dict(rBaux_tpd=1000.0, rBauxA_pct=45.0, rMud_tpd=400.0, rMudA_pct=16.0),
      tags=["冶金", "氧化铝", "溶出率"], sid="VS-BAYER-01",
      boundary=["矿量或品位非正、赤泥量为负返回 0 且 ok=FALSE",
                "赤泥量须折算干基；用湿赤泥会把溶出率算高 2~4 个百分点"],
      example="rY := FC_DL_AluminaBayerDigestionYieldCalc(1000.0, 45.0, 400.0, 16.0, rOut, bOk);"),

    Q("FC_DL_LeadBlastFurnaceCokeRateCalc", "DL_Process", "铅鼓风炉焦率",
      ["焦率 = 焦炭量 / 炉料量 × 100，% ；铅鼓风炉典型 7~9%。",
       "焦率是炉况冷热的最直观指标，配炭量靠它反推。"],
      [("rCoke_tpd", "REAL", "焦炭量 t/d"), ("rCharge_tpd", "REAL", "炉料量 t/d")],
      [("rRate_pct", "REAL", "焦率 %"), ("bOk", "BOOL", "数据有效")],
      """    rRate_pct := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rCharge_tpd <= 0.0 THEN
        RETURN;                            // 无炉料：配料秤故障
    END_IF;
    IF rCoke_tpd < 0.0 THEN
        RETURN;                            // 负焦量：计量反号
    END_IF;
    rRate_pct := 100.0 * rCoke_tpd / rCharge_tpd;   // 焦率
    IF rRate_pct > 20.0 THEN
        rRate_pct := 0.0;                  // 超 20%：炉料或焦量口径错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*rCoke_tpd/rCharge_tpd",
      vec=dict(rCoke_tpd=45.0, rCharge_tpd=600.0),
      tags=["冶金", "铅", "焦率"], sid="VS-PB-BF-01",
      boundary=["炉料非正、焦量为负或焦率超 20% 返回 0 且 ok=FALSE",
                "炉料量含返渣与熔剂；只算精矿会使焦率虚高 1.5~2 个百分点"],
      example="rR := FC_DL_LeadBlastFurnaceCokeRateCalc(45.0, 600.0, rOut, bOk);"),

    Q("FC_DL_NickelElectrorefiningCellVoltCalc", "DL_Process", "镍电解精炼槽电压",
      ["槽电压 = 可逆电位 + 阳极过电位 + 阴极过电位 + I·R，四项分列便于定位。",
       "槽电压每高 0.1 V，吨镍多耗 82 kWh；极距与隔膜阻力是主因。"],
      [("rErev_V", "REAL", "可逆电位 V"), ("rEtaA_V", "REAL", "阳极过电位 V"),
       ("rEtaC_V", "REAL", "阴极过电位 V"), ("rI_kA", "REAL", "电流 kA"),
       ("rR_ohm", "REAL", "电解液与接触总电阻 Ω")],
      [("rU_V", "REAL", "槽电压 V"), ("bOk", "BOOL", "数据有效")],
      """    rU_V := 0.0;                           // 默认出口
    bOk := FALSE;
    IF (rI_kA <= 0.0) OR (rR_ohm <= 0.0) THEN
        RETURN;                            // 电流或电阻非正：回路数据缺失
    END_IF;
    IF (rEtaA_V < 0.0) OR (rEtaC_V < 0.0) THEN
        RETURN;                            // 过电位为负：极化数据错
    END_IF;
    rU_V := rErev_V + rEtaA_V + rEtaC_V + rI_kA * rR_ohm * 1000.0;   // 槽电压
    IF (rU_V < 1.0) OR (rU_V > 6.0) THEN
        rU_V := 0.0;                       // 越 [1,6] V：非镍电解工况
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rErev_V+rEtaA_V+rEtaC_V+rI_kA*rR_ohm*1000.0",
      vec=dict(rErev_V=0.55, rEtaA_V=0.35, rEtaC_V=0.3, rI_kA=10.0, rR_ohm=0.000035),
      tags=["冶金", "镍", "槽电压"], sid="VS-NI-ER-01",
      boundary=["电流或电阻非正、过电位为负返回 0 且 ok=FALSE；槽压越 [1,6] V 判非本工况",
                "电阻为整槽总电阻（含极板接触）；只取电解液电阻会漏掉 30~40% 压降"],
      example="rU := FC_DL_NickelElectrorefiningCellVoltCalc(0.55, 0.35, 0.30, 10.0, 0.000035, rOut, bOk);"),
]
