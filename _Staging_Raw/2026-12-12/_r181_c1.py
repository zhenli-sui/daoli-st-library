# -*- coding: utf-8 -*-
"""R181 班1 · C1 包：葡萄酒/酱油/化肥合成氨/甲醇/涂料胶粘剂/洗涤日化/生物质/飞轮/阳极氧化 25 件
选题依据：R181 域覆盖探针（registry name+tags 命中数）—— 葡萄酒 0 / 酱油 0 / 化肥 2 / 合成氨 1 /
甲醇 1 / 涂料 1 / 胶粘剂 1 / 洗涤剂 1 / 化妆品 1 / 生物质 1 / 飞轮 1 / 阳极氧化 1 / 木材 1。
"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_WineFermentCoolLoadCalc", "DL_Process", "葡萄酒发酵降温冷负荷",
      ["冷负荷 kW = 酒醪质量 × 比热 × 需降温度 / 降温时长(s)。",
       "酒精发酵放热约 100 kJ/kg 糖，工艺降温必须按醪液热容反算，不能用罐体容积估算。"],
      [("rMust_kg", "REAL", "醪液质量 kg"), ("rCp_kJkgK", "REAL", "醪液比热 kJ/(kg·K)"),
       ("rDrop_K", "REAL", "需降温差 K"), ("rHours", "REAL", "降温时长 h")],
      [("rLoad_kW", "REAL", "平均冷负荷 kW"), ("bOk", "BOOL", "数据有效")],
      """    rLoad_kW := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rMust_kg <= 0.0) OR (rMust_kg > 200000.0) THEN
        RETURN;                            // 质量越界：罐容或密度录入错
    END_IF;
    IF (rCp_kJkgK <= 0.0) OR (rCp_kJkgK > 5.0) THEN
        RETURN;                            // 比热越界：介质不是葡萄醪
    END_IF;
    IF (rDrop_K <= 0.0) OR (rDrop_K > 30.0) THEN
        RETURN;                            // 温差越界：目标温度设定错
    END_IF;
    IF (rHours <= 0.0) OR (rHours > 240.0) THEN
        RETURN;                            // 时长越界
    END_IF;
    rLoad_kW := rMust_kg * rCp_kJkgK * rDrop_K / (rHours * 3600.0);   // kJ/s 即 kW
    bOk := TRUE;""",
      py="rMust_kg*rCp_kJkgK*rDrop_K/(rHours*3600.0)",
      vec=dict(rMust_kg=20000.0, rCp_kJkgK=3.9, rDrop_K=6.0, rHours=24.0),
      tags=["葡萄酒", "酒精发酵", "冷负荷", "醪液"], sid="VS-WINE-COOL-01",
      boundary=["任一入参越界返回 0 且 ok=FALSE，不做钳位",
                "只算显热；酒精发酵本身放热须另按产糖速率叠加，否则冷机选型偏小"],
      example="rQ := FC_DL_WineFermentCoolLoadCalc(20000.0, 3.9, 6.0, 24.0, rOut, bOk);"),

    Q("FC_DL_WineMlfCompletionCalc", "DL_Process", "苹果酸乳酸发酵完成度",
      ["完成度 = 乳酸 / (乳酸 + 苹果酸)，无量纲。",
       "苹果酸乳酸发酵把尖酸转成柔酸，完成度 ≥0.90 才可下胶，提前终止会返酸。"],
      [("rMalic_gL", "REAL", "苹果酸 g/L"), ("rLactic_gL", "REAL", "乳酸 g/L")],
      [("rRatio", "REAL", "完成度 0~1"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rMalic_gL < 0.0) OR (rMalic_gL > 15.0) THEN
        RETURN;                            // 苹果酸越界：色谱结果异常
    END_IF;
    IF (rLactic_gL < 0.0) OR (rLactic_gL > 15.0) THEN
        RETURN;                            // 乳酸越界
    END_IF;
    IF (rMalic_gL + rLactic_gL <= 0.0001) THEN
        RETURN;                            // 双零：取样管空或未进样
    END_IF;
    rRatio := rLactic_gL / (rMalic_gL + rLactic_gL);   // 摩尔近似按质量比
    bOk := TRUE;""",
      py="rLactic_gL/(rMalic_gL+rLactic_gL)",
      vec=dict(rMalic_gL=0.4, rLactic_gL=1.6),
      tags=["葡萄酒", "brew", "苹果酸乳酸", "完成度"], sid="VS-WINE-MLF-01",
      boundary=["任一浓度越界或双零返回 0 且 ok=FALSE",
                "按质量比替代摩尔比，两者分子量差 0.5%，工艺判据不受影响"],
      example="rR := FC_DL_WineMlfCompletionCalc(0.4, 1.6, rOut, bOk);"),

    Q("FC_DL_WineFreeSo2MolecularCalc", "DL_Process", "游离 SO2 分子态占比",
      ["分子态占比 f = 1 / (1 + 10^(pKa − pH))，pKa=1.81（25 ℃）。",
       "只有分子态 SO2 有杀菌力，pH 每升 0.1 分子态降约 20%；pH 3.4 时分子态约占游离 SO2 的 2.5%。"],
      [("rPh", "REAL", "酒液 pH"), ("rFreeSo2_mgL", "REAL", "游离 SO2 mg/L")],
      [("rMolecular_mgL", "REAL", "分子态 SO2 mg/L"), ("bOk", "BOOL", "数据有效")],
      """    rMolecular_mgL := 0.0;                 // 默认安全出口
    bOk := FALSE;
    IF (rPh < 2.5) OR (rPh > 4.5) THEN
        RETURN;                            // pH 越界：电极漂移或未校准
    END_IF;
    IF (rFreeSo2_mgL < 0.0) OR (rFreeSo2_mgL > 200.0) THEN
        RETURN;                            // 浓度越界
    END_IF;
    rMolecular_mgL := rFreeSo2_mgL / (1.0 + EXPT(10.0, rPh - 1.81));   // pKa-pH 取 pH-pKa，pH 越高分子态越少
    bOk := TRUE;""",
      py="rFreeSo2_mgL/(1.0+10.0**(rPh-1.81))",
      vec=dict(rPh=3.4, rFreeSo2_mgL=30.0),
      tags=["葡萄酒", "brew", "二氧化硫", "pH"], sid="VS-WINE-SO2-01",
      boundary=["pH 越 [2.5,4.5]、浓度越 [0,200] mg/L 返回 0 且 ok=FALSE",
                "pKa 取 25 ℃ 值 1.81；温度每降 10 ℃ pKa 升约 0.04，低温罐需另加修正"],
      example="rM := FC_DL_WineFreeSo2MolecularCalc(3.4, 30.0, rOut, bOk);"),

    Q("FC_DL_SoySauceBrineSalinityCalc", "DL_Process", "酱油盐水波美度换算盐分",
      ["盐水密度 ρ = 145 / (145 − °Bé)，盐质量分数 w = (ρ − 1) × 100 / 0.7（NaCl 近似系数）。",
       "盐水浓度决定渗透压与杂菌抑制，波美计读数必须折成质量分数才能配料。"],
      [("rBe", "REAL", "波美度 °Bé")],
      [("rSalt_pct", "REAL", "盐质量分数 %"), ("bOk", "BOOL", "数据有效")],
      """    rSalt_pct := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rBe < 0.0) OR (rBe > 30.0) THEN
        RETURN;                            // 波美度越界：盐水未溶解或读错刻度
    END_IF;
    IF rBe >= 145.0 THEN
        RETURN;                            // 分母保护
    END_IF;
    rSalt_pct := (145.0 / (145.0 - rBe) - 1.0) * 100.0 / 0.7;   // 密度→质量分数
    bOk := TRUE;""",
      py="(145.0/(145.0-rBe)-1.0)*100.0/0.7",
      vec=dict(rBe=18.0),
      tags=["食品", "酱油", "盐水", "波美度"], sid="VS-SOY-BRINE-01",
      boundary=["波美度越 [0,30] 返回 0 且 ok=FALSE",
                "0.7 为 NaCl 在 20 ℃ 的近似密度增量系数，含味精/糖的复配盐水须用实测密度"],
      example="rW := FC_DL_SoySauceBrineSalinityCalc(18.0, rOut, bOk);"),

    Q("FC_DL_SoySauceKojiMoistureCalc", "DL_Process", "酱油成曲含水率",
      ["含水率 w = (湿重 − 干重) / 湿重 × 100%。",
       "成曲含水 48~52% 时酶活最高，偏高易污染、偏低抑制米曲霉生长。"],
      [("rWet_kg", "REAL", "成曲湿重 kg"), ("rDry_kg", "REAL", "烘干后干重 kg")],
      [("rMoist_pct", "REAL", "含水率 %"), ("bOk", "BOOL", "数据有效")],
      """    rMoist_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rWet_kg <= 0.0) OR (rWet_kg > 50000.0) THEN
        RETURN;                            // 湿重越界
    END_IF;
    IF (rDry_kg <= 0.0) OR (rDry_kg >= rWet_kg) THEN
        RETURN;                            // 干重非法：称量顺序或天平错
    END_IF;
    rMoist_pct := (rWet_kg - rDry_kg) / rWet_kg * 100.0;   // 湿基含水率
    bOk := TRUE;""",
      py="(rWet_kg-rDry_kg)/rWet_kg*100.0",
      vec=dict(rWet_kg=50.0, rDry_kg=25.0),
      tags=["食品", "酱油", "制曲", "含水率"], sid="VS-SOY-KOJI-01",
      boundary=["湿重越 (0,50000]、干重非法返回 0 且 ok=FALSE",
                "湿基口径；科研文献常用干基，换算 w_d = w_w/(1−w_w)，不可直接比对"],
      example="rM := FC_DL_SoySauceKojiMoistureCalc(50.0, 25.0, rOut, bOk);"),

    Q("FC_DL_SoySauceAminoNitrogenYieldCalc", "DL_Process", "酱油氨基酸态氮得率",
      ["得率 = 成品氨基酸态氮 / 原料全氮投入 × 100%，单位均为 g。",
       "得率是酱油蛋白利用率的核心指标，一级酱油要求 ≥ 0.55 且全氮利用率 ≥ 78%。"],
      [("rProduct_an_g", "REAL", "成品氨基态氮总量 g"), ("rInput_tn_g", "REAL", "原料全氮投入 g")],
      [("rYield_pct", "REAL", "氮得率 %"), ("bOk", "BOOL", "数据有效")],
      """    rYield_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rInput_tn_g <= 0.0) OR (rInput_tn_g > 100000.0) THEN
        RETURN;                            // 投入氮越界：配方未下达
    END_IF;
    IF (rProduct_an_g < 0.0) OR (rProduct_an_g > rInput_tn_g) THEN
        RETURN;                            // 产氮大于投入：计量口径混用
    END_IF;
    rYield_pct := rProduct_an_g / rInput_tn_g * 100.0;   // 得率
    bOk := TRUE;""",
      py="rProduct_an_g/rInput_tn_g*100.0",
      vec=dict(rProduct_an_g=70000.0, rInput_tn_g=100000.0),
      tags=["食品", "酱油", "氮得率", "蛋白"], sid="VS-SOY-AN-01",
      boundary=["投入氮越 (0,100000]、产氮大于投入返回 0 且 ok=FALSE",
                "氨基酸态氮与全氮均为质量口径；若一方为浓度须先乘体积，禁止混算"],
      example="rY := FC_DL_SoySauceAminoNitrogenYieldCalc(70000.0, 100000.0, rOut, bOk);"),

    Q("FC_DL_UreaNh3Co2MolarRatioCalc", "DL_Process", "尿素合成氨碳比",
      ["氨碳比 = NH3 摩尔流量 / CO2 摩尔流量；化学计量为 2.0，过量氨提高转化率。",
       "氨碳比低于 2.6 时转化率骤降且氨基甲酸铵腐蚀加剧，是本工段第一联锁量。"],
      [("rNh3_kmolh", "REAL", "氨摩尔流量 kmol/h"), ("rCo2_kmolh", "REAL", "CO2 摩尔流量 kmol/h")],
      [("rRatio", "REAL", "氨碳摩尔比"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rNh3_kmolh <= 0.0) OR (rNh3_kmolh > 50000.0) THEN
        RETURN;                            // 氨流量越界
    END_IF;
    IF (rCo2_kmolh <= 0.0) OR (rCo2_kmolh > 25000.0) THEN
        RETURN;                            // CO2 流量越界：压缩机停机
    END_IF;
    rRatio := rNh3_kmolh / rCo2_kmolh;     // 摩尔比
    bOk := TRUE;""",
      py="rNh3_kmolh/rCo2_kmolh",
      vec=dict(rNh3_kmolh=36000.0, rCo2_kmolh=12000.0),
      tags=["化工", "化肥", "尿素", "合成氨"], sid="VS-UREA-NC-01",
      boundary=["流量越界返回 0 且 ok=FALSE，禁止以 0 除继续算",
                "摩尔比口径；工业上还常报体积比，换算须按同温同压，跨口径比对会错 5~8%"],
      example="rR := FC_DL_UreaNh3Co2MolarRatioCalc(36000.0, 12000.0, rOut, bOk);"),

    Q("FC_DL_AmmoniaReformerSteamCarbonCalc", "DL_Process", "一段转化炉水碳比",
      ["水碳比 = 蒸汽摩尔流量 / 原料碳摩尔流量；天然气按 CH4 计 1 kmol 含 1 kmol C。",
       "水碳比 3.0~3.5 抑制析碳，低于 2.8 数小时即结碳堵管。"],
      [("rSteam_kmolh", "REAL", "蒸汽 kmol/h"), ("rNg_nm3h", "REAL", "天然气 Nm³/h")],
      [("rRatio", "REAL", "水碳摩尔比"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rSteam_kmolh <= 0.0) OR (rSteam_kmolh > 200000.0) THEN
        RETURN;                            // 蒸汽流量越界
    END_IF;
    IF (rNg_nm3h <= 0.0) OR (rNg_nm3h > 60000.0) THEN
        RETURN;                            // 天然气流量越界
    END_IF;
    rRatio := rSteam_kmolh / (rNg_nm3h / 22.414);   // 标况 22.414 Nm³/kmol
    bOk := TRUE;""",
      py="rSteam_kmolh/(rNg_nm3h/22.414)",
      vec=dict(rSteam_kmolh=9000.0, rNg_nm3h=60000.0),
      tags=["化工", "合成氨", "转化炉", "水碳比"], sid="VS-NH3-SC-01",
      boundary=["流量越界返回 0 且 ok=FALSE",
                "22.414 Nm³/kmol 为 0 ℃ 101.325 kPa 标况；若按 20 ℃ 工况须换 24.05，否则水碳比偏低 7%"],
      example="rR := FC_DL_AmmoniaReformerSteamCarbonCalc(9000.0, 60000.0, rOut, bOk);"),

    Q("FC_DL_AmmoniaLoopPurgeFlowCalc", "DL_Process", "合成回路弛放气量",
      ["惰性气平衡：弛放量 P = 新鲜气量 F × 入口气惰性分数 / (控制上限 − 入口气惰性分数)。",
       "弛放不足惰性气累积压差升高、转化率下降；过量则氢损增大，是本工段主要经济杠杆。"],
      [("rFeed_kmolh", "REAL", "新鲜气 kmol/h"), ("rInertIn", "REAL", "入口气惰性摩尔分数"),
       ("rInertLimit", "REAL", "回路惰性控制上限分数")],
      [("rPurge_kmolh", "REAL", "弛放气 kmol/h"), ("bOk", "BOOL", "数据有效")],
      """    rPurge_kmolh := 0.0;                   // 默认安全出口
    bOk := FALSE;
    IF (rFeed_kmolh <= 0.0) OR (rFeed_kmolh > 100000.0) THEN
        RETURN;                            // 新鲜气量越界
    END_IF;
    IF (rInertIn < 0.0) OR (rInertIn >= 0.2) THEN
        RETURN;                            // 入口惰性越界：分析仪故障
    END_IF;
    IF rInertLimit <= rInertIn THEN
        RETURN;                            // 上限低于入口：工况设定错，方程无解
    END_IF;
    rPurge_kmolh := rFeed_kmolh * rInertIn / (rInertLimit - rInertIn);   // 稳态惰性平衡
    bOk := TRUE;""",
      py="rFeed_kmolh*rInertIn/(rInertLimit-rInertIn)",
      vec=dict(rFeed_kmolh=10000.0, rInertIn=0.05, rInertLimit=0.15),
      tags=["化工", "合成氨", "弛放气", "惰性气"], sid="VS-NH3-PURGE-01",
      boundary=["入口惰性越 [0,0.2)、上限不高于入口返回 0 且 ok=FALSE",
                "稳态平衡式；开停车与催化剂升温阶段惰性气未平衡，须按动态模型另行估算"],
      example="rP := FC_DL_AmmoniaLoopPurgeFlowCalc(10000.0, 0.05, 0.15, rOut, bOk);"),

    Q("FC_DL_MethanolH2CoRatioCalc", "DL_Process", "甲醇合成氢碳比",
      ["氢碳比 = (H2 − CO2) / (CO + CO2)，摩尔比，理论最优 2.05~2.10。",
       "偏低碳效下降、副产二甲醚增多；偏高则循环气放空增大。"],
      [("rH2", "REAL", "H2 摩尔分数 %"), ("rCo", "REAL", "CO 摩尔分数 %"),
       ("rCo2", "REAL", "CO2 摩尔分数 %")],
      [("rRatio", "REAL", "氢碳比"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rCo + rCo2 <= 0.0001) THEN
        RETURN;                            // 碳氧化物为零：色谱未出峰
    END_IF;
    IF (rCo < 0.0) OR (rCo2 < 0.0) OR (rH2 < 0.0) THEN
        RETURN;                            // 分数为负：分析仪错
    END_IF;
    IF (rCo + rCo2) > 100.0 THEN
        RETURN;                            // 合计越界
    END_IF;
    rRatio := (rH2 - rCo2) / (rCo + rCo2);   // 氢碳比定义式
    bOk := TRUE;""",
      py="(rH2-rCo2)/(rCo+rCo2)",
      vec=dict(rH2=72.0, rCo=12.0, rCo2=8.0),
      tags=["化工", "甲醇", "氢碳比", "合成气"], sid="VS-MEOH-HC-01",
      boundary=["碳氧化物合计为 0 或任一为负返回 0 且 ok=FALSE",
                "分母为 CO+CO2 并非全部碳；含甲烷时甲烷不计入，与设计院口径一致"],
      example="rR := FC_DL_MethanolH2CoRatioCalc(72.0, 12.0, 8.0, rOut, bOk);"),

    Q("FC_DL_MethanolColumnRefluxRatioCalc", "DL_Process", "甲醇精馏回流比",
      ["回流比 R = 回流量 / 采出量，质量或摩尔同口径。",
       "回流比直接决定塔顶甲醇纯度与再沸负荷，R 降低 0.2 约省蒸汽 8% 但纯度掉 0.3%。"],
      [("rReflux_kgh", "REAL", "回流量 kg/h"), ("rDistill_kgh", "REAL", "塔顶采出量 kg/h")],
      [("rRatio", "REAL", "回流比"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rDistill_kgh <= 0.0) OR (rDistill_kgh > 200000.0) THEN
        RETURN;                            // 采出量为零：塔顶调节阀全关
    END_IF;
    IF (rReflux_kgh < 0.0) OR (rReflux_kgh > 1000000.0) THEN
        RETURN;                            // 回流量越界
    END_IF;
    rRatio := rReflux_kgh / rDistill_kgh;  // 回流比
    bOk := TRUE;""",
      py="rReflux_kgh/rDistill_kgh",
      vec=dict(rReflux_kgh=8000.0, rDistill_kgh=5000.0),
      tags=["化工", "甲醇", "精馏", "回流比"], sid="VS-MEOH-RR-01",
      boundary=["采出量越 (0,200000]、回流量越界返回 0 且 ok=FALSE",
                "外回流比口径；内回流需乘塔顶冷凝液过冷修正，两口径不可混用"],
      example="rR := FC_DL_MethanolColumnRefluxRatioCalc(8000.0, 5000.0, rOut, bOk);"),

    Q("FC_DL_CoatingPigmentVolumeConcCalc", "DL_Process", "涂料颜料体积浓度",
      ["PVC = V颜料 / (V颜料 + V基料) × 100%，体积分数。",
       "PVC 越过临界值 CPVC 后漆膜孔隙率骤升、耐蚀性断崖下降，是配方设计的硬边界。"],
      [("rPig_vol", "REAL", "颜料体积份"), ("rBind_vol", "REAL", "基料体积份")],
      [("rPvc_pct", "REAL", "颜料体积浓度 %"), ("bOk", "BOOL", "数据有效")],
      """    rPvc_pct := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rPig_vol < 0.0) OR (rPig_vol > 1000.0) THEN
        RETURN;                            // 颜料体积份越界
    END_IF;
    IF (rBind_vol <= 0.0) OR (rBind_vol > 1000.0) THEN
        RETURN;                            // 基料为零：配方缺成膜物
    END_IF;
    rPvc_pct := rPig_vol / (rPig_vol + rBind_vol) * 100.0;   // PVC
    bOk := TRUE;""",
      py="rPig_vol/(rPig_vol+rBind_vol)*100.0",
      vec=dict(rPig_vol=35.0, rBind_vol=65.0),
      tags=["涂料", "颜料体积浓度", "配方"], sid="VS-COAT-PVC-01",
      boundary=["颜料体积份越界、基料为零返回 0 且 ok=FALSE",
                "体积份须由质量份除以各自密度得到；直接用质量份算 PVC 会高估 10~20 个点"],
      example="rP := FC_DL_CoatingPigmentVolumeConcCalc(35.0, 65.0, rOut, bOk);"),

    Q("FC_DL_CoatingDftFromWetFilmCalc", "DL_Process", "湿膜厚度折算干膜厚度",
      ["干膜厚度 DFT = 湿膜厚度 WFT × 体积固含 VS。",
       "现场用湿膜梳测厚再折干膜，可提前发现膜厚不足，避免附着力与盐雾不合格。"],
      [("rWft_um", "REAL", "湿膜厚度 μm"), ("rVs_pct", "REAL", "体积固含 %")],
      [("rDft_um", "REAL", "干膜厚度 μm"), ("bOk", "BOOL", "数据有效")],
      """    rDft_um := 0.0;                        // 默认安全出口
    bOk := FALSE;
    IF (rWft_um <= 0.0) OR (rWft_um > 1000.0) THEN
        RETURN;                            // 湿膜越界：测厚梳选错量程
    END_IF;
    IF (rVs_pct <= 0.0) OR (rVs_pct > 100.0) THEN
        RETURN;                            // 固含越界
    END_IF;
    rDft_um := rWft_um * rVs_pct / 100.0;  // 体积守恒
    bOk := TRUE;""",
      py="rWft_um*rVs_pct/100.0",
      vec=dict(rWft_um=200.0, rVs_pct=45.0),
      tags=["涂料", "涂装", "膜厚", "湿膜"], sid="VS-COAT-DFT-01",
      boundary=["湿膜越 (0,1000] μm、固含越 (0,100] 返回 0 且 ok=FALSE",
                "体积固含口径；用质量固含折算会高估干膜约 15%（溶剂密度低于树脂）"],
      example="rD := FC_DL_CoatingDftFromWetFilmCalc(200.0, 45.0, rOut, bOk);"),

    Q("FC_DL_AdhesiveSpreadRateCalc", "DL_Process", "胶粘剂涂布量",
      ["涂布量 g/m² = 耗胶质量 / 涂胶面积；双面涂胶须乘 2。",
       "涂布量不足产生缺胶气泡，过量则溢胶污染辊筒，是复合工序的首位质量因子。"],
      [("rGlue_g", "REAL", "单班耗胶 g"), ("rArea_m2", "REAL", "涂胶面积 m²"),
       ("rFaces", "REAL", "涂胶面数 1 或 2")],
      [("rSpread_gm2", "REAL", "涂布量 g/m²"), ("bOk", "BOOL", "数据有效")],
      """    rSpread_gm2 := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rGlue_g <= 0.0) OR (rGlue_g > 1000000.0) THEN
        RETURN;                            // 耗胶越界
    END_IF;
    IF (rArea_m2 <= 0.0) OR (rArea_m2 > 100000.0) THEN
        RETURN;                            // 面积越界：计米器故障
    END_IF;
    IF (rFaces < 1.0) OR (rFaces > 2.0) THEN
        RETURN;                            // 面数非法
    END_IF;
    rSpread_gm2 := rGlue_g / (rArea_m2 * rFaces);   // 单面涂布量
    bOk := TRUE;""",
      py="rGlue_g/(rArea_m2*rFaces)",
      vec=dict(rGlue_g=24000.0, rArea_m2=800.0, rFaces=2.0),
      tags=["胶粘剂", "涂布量", "复合"], sid="VS-ADH-SPREAD-01",
      boundary=["耗胶越 (0,1e6] g、面积越 (0,1e5] m²、面数越 [1,2] 返回 0 且 ok=FALSE",
                "含溶剂胶按湿胶计；换算干胶须乘固含，两口径在来料检验中常被混用"],
      example="rS := FC_DL_AdhesiveSpreadRateCalc(24000.0, 800.0, 2.0, rOut, bOk);"),

    Q("FC_DL_AdhesiveOpenTimeChk", "DL_Process", "胶粘剂晾置时间窗口判据",
      ["可用时间余量 = 晾置时限 × (1 − 环境温度系数) − 已晾置时间；余量 <0 判超时。",
       "温度每升 10 ℃ 开放时间约减半，故引入 2^((T−Tref)/10) 折算，避免高温季批量脱胶。"],
      [("rOpen_s", "REAL", "标称开放时间 s"), ("rElapsed_s", "REAL", "已晾置时间 s"),
       ("rTemp_C", "REAL", "环境温度 ℃"), ("rTref_C", "REAL", "标定温度 ℃")],
      [("rRemain_s", "REAL", "剩余可用时间 s"), ("bOk", "BOOL", "判据有效")],
      """    rRemain_s := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rOpen_s <= 0.0) OR (rOpen_s > 36000.0) THEN
        RETURN;                            // 开放时间越界
    END_IF;
    IF (rElapsed_s < 0.0) OR (rElapsed_s > 36000.0) THEN
        RETURN;                            // 已晾置越界
    END_IF;
    IF (rTemp_C < -20.0) OR (rTemp_C > 60.0) THEN
        RETURN;                            // 温度越界
    END_IF;
    IF (rTref_C < 0.0) OR (rTref_C > 40.0) THEN
        RETURN;                            // 标定温度越界
    END_IF;
    rRemain_s := rOpen_s / EXPT(2.0, (rTemp_C - rTref_C) / 10.0) - rElapsed_s;   // 温度折算后余量
    bOk := (rRemain_s > 0.0);              // 余量为负即超时
""",
      py="rOpen_s/(2.0**((rTemp_C-rTref_C)/10.0))-rElapsed_s",
      vec=dict(rOpen_s=120.0, rElapsed_s=30.0, rTemp_C=30.0, rTref_C=20.0),
      tags=["胶粘剂", "晾置时间", "开放时间"], sid="VS-ADH-OPEN-01",
      boundary=["任一入参越界返回 0 且 ok=FALSE；余量 ≤0 时 bOk=FALSE 表示超时",
                "2^(ΔT/10) 为经验折算（Q10 法则）；反应型胶须用厂家温度-时间曲线，不可通用"],
      example="rR := FC_DL_AdhesiveOpenTimeChk(120.0, 30.0, 30.0, 20.0, rOut, bOk);"),

    Q("FC_DL_DetergentBuilderRatioCalc", "DL_Process", "洗涤剂助剂配比",
      ["助剂比 = 助剂质量 / 表面活性剂质量；洗衣粉常规 1.2~2.0。",
       "助剂络合硬水离子，比例偏低在硬水区去污力骤降，偏高则灰分与结块上升。"],
      [("rBuilder_kg", "REAL", "助剂质量 kg"), ("rSurf_kg", "REAL", "表面活性剂质量 kg")],
      [("rRatio", "REAL", "助剂与活性物质量比"), ("bOk", "BOOL", "数据有效")],
      """    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rSurf_kg <= 0.0) OR (rSurf_kg > 100000.0) THEN
        RETURN;                            // 活性物为零：配方未投料
    END_IF;
    IF (rBuilder_kg < 0.0) OR (rBuilder_kg > 200000.0) THEN
        RETURN;                            // 助剂越界
    END_IF;
    rRatio := rBuilder_kg / rSurf_kg;      // 质量比
    bOk := TRUE;""",
      py="rBuilder_kg/rSurf_kg",
      vec=dict(rBuilder_kg=1800.0, rSurf_kg=1200.0),
      tags=["洗涤剂", "助剂", "洗衣粉", "络合"], sid="VS-DET-BLD-01",
      boundary=["活性物为零、助剂越界返回 0 且 ok=FALSE",
                "按 100% 活性物折算；市售 AES 为 70% 膏体，直接按投料量算会低估助剂需求 30%"],
      example="rR := FC_DL_DetergentBuilderRatioCalc(1800.0, 1200.0, rOut, bOk);"),

    Q("FC_DL_DetergentActiveMatterCalc", "DL_Process", "洗涤剂活性物含量",
      ["活性物 % = Σ(各组分投料量 × 其活性含量) / 成品总量 × 100%。",
       "活性物是去污力的直接标度，掺入元明粉后总量不变而活性物下降，必须以实测把关。"],
      [("rAes_kg", "REAL", "AES 投料 kg"), ("rAesAct_pct", "REAL", "AES 活性含量 %"),
       ("rLas_kg", "REAL", "LAS 投料 kg"), ("rLasAct_pct", "REAL", "LAS 活性含量 %"),
       ("rTotal_kg", "REAL", "成品总量 kg")],
      [("rActive_pct", "REAL", "成品活性物 %"), ("bOk", "BOOL", "数据有效")],
      """    rActive_pct := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rTotal_kg <= 0.0) OR (rTotal_kg > 500000.0) THEN
        RETURN;                            // 总量越界
    END_IF;
    IF (rAes_kg < 0.0) OR (rLas_kg < 0.0) THEN
        RETURN;                            // 投料为负
    END_IF;
    IF (rAesAct_pct <= 0.0) OR (rAesAct_pct > 100.0) THEN
        RETURN;                            // 活性含量越界
    END_IF;
    IF (rLasAct_pct <= 0.0) OR (rLasAct_pct > 100.0) THEN
        RETURN;                            // 活性含量越界
    END_IF;
    rActive_pct := (rAes_kg * rAesAct_pct + rLas_kg * rLasAct_pct) / rTotal_kg;   // 加权求和后除总量
    bOk := TRUE;""",
      py="(rAes_kg*rAesAct_pct+rLas_kg*rLasAct_pct)/rTotal_kg",
      vec=dict(rAes_kg=120.0, rAesAct_pct=70.0, rLas_kg=80.0, rLasAct_pct=96.0, rTotal_kg=1000.0),
      tags=["洗涤剂", "活性物", "配方"], sid="VS-DET-ACT-01",
      boundary=["总量越 (0,5e5]、投料为负、活性含量越 (0,100] 返回 0 且 ok=FALSE",
                "只计阴/非离子两大主活性物；皂基与酶制剂须另列，否则总活性物偏低 3~5 点"],
      example="rA := FC_DL_DetergentActiveMatterCalc(120.0, 70.0, 80.0, 96.0, 1000.0, rOut, bOk);"),

    Q("FC_DL_CosmeticEmulsifierHlbCalc", "DL_Process", "乳化体系所需 HLB 与乳化剂用量",
      ["所需 HLB = Σ(油相质量分数 × 该油相所需 HLB)；乳化剂用量 = 油相总量 × 用量系数。",
       "HLB 偏离 1.5 以上即出现分层，是膏霜类开发首轮必算项。"],
      [("rOilA_pct", "REAL", "油相 A 占油相比例 %"), ("rHlbA", "REAL", "油相 A 所需 HLB"),
       ("rOilB_pct", "REAL", "油相 B 占油相比例 %"), ("rHlbB", "REAL", "油相 B 所需 HLB"),
       ("rOilTotal_pct", "REAL", "油相占配方 %"), ("rCoef", "REAL", "乳化剂用量系数")],
      [("rHlbReq", "REAL", "体系所需 HLB"), ("rEmul_pct", "REAL", "乳化剂占配方 %"),
       ("bOk", "BOOL", "计算有效")],
      """    rHlbReq := 0.0;                        // 默认安全出口
    rEmul_pct := 0.0;
    bOk := FALSE;
    IF (rOilA_pct < 0.0) OR (rOilA_pct > 100.0) THEN
        RETURN;                            // 比例越界
    END_IF;
    IF (rOilB_pct < 0.0) OR (rOilB_pct > 100.0) THEN
        RETURN;                            // 比例越界
    END_IF;
    IF ABS((rOilA_pct + rOilB_pct) - 100.0) > 0.5 THEN
        RETURN;                            // 两油相比例不合 100%：配方表漏项
    END_IF;
    IF (rOilTotal_pct <= 0.0) OR (rOilTotal_pct > 60.0) THEN
        RETURN;                            // 油相总量越界
    END_IF;
    IF (rCoef <= 0.0) OR (rCoef > 0.5) THEN
        RETURN;                            // 用量系数越界
    END_IF;
    rHlbReq := rOilA_pct / 100.0 * rHlbA + rOilB_pct / 100.0 * rHlbB;   // 加权 HLB
    rEmul_pct := rOilTotal_pct * rCoef;    // 乳化剂占配方百分比
    bOk := TRUE;""",
      py="rOilA_pct/100.0*rHlbA+rOilB_pct/100.0*rHlbB",
      vec=dict(rOilA_pct=60.0, rHlbA=11.0, rOilB_pct=40.0, rHlbB=7.0, rOilTotal_pct=20.0, rCoef=0.15),
      tags=["化妆品", "乳化", "HLB", "膏霜"], sid="VS-COS-HLB-01",
      boundary=["油相比例不合 100%（容差 0.5）、油相总量越 (0,60]、系数越 (0,0.5] 返回 0 且 ok=FALSE",
                "仅两油相二元体系；三相以上须逐项加入，且 HLB 加和法对含氟油不适用"],
      example="rH := FC_DL_CosmeticEmulsifierHlbCalc(60.0, 11.0, 40.0, 7.0, 20.0, 0.15, rH2, rE, bOk);"),

    Q("FC_DL_CosmeticOintmentYieldStressCalc", "DL_Process", "膏体屈服应力估算",
      ["屈服应力 τ0 = 3 × 稠度系数 K × (转速指数 n 修正)，按 Herschel-Bulkley 近似取 τ0 ≈ 3K。",
       "屈服应力低于 20 Pa 灌装后易流挂，高于 120 Pa 则泵送困难、灌装嘴拉丝。"],
      [("rK", "REAL", "稠度系数 Pa·s^n"), ("rN", "REAL", "流动指数 n")],
      [("rTau0_Pa", "REAL", "屈服应力 Pa"), ("bOk", "BOOL", "数据有效")],
      """    rTau0_Pa := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rK <= 0.0) OR (rK > 500.0) THEN
        RETURN;                            // 稠度系数越界
    END_IF;
    IF (rN <= 0.0) OR (rN > 1.2) THEN
        RETURN;                            // 流动指数越界：非膏体流型
    END_IF;
    rTau0_Pa := 3.0 * rK * rN;             // 近似式，随 n 线性修正
    bOk := TRUE;""",
      py="3.0*rK*rN",
      vec=dict(rK=40.0, rN=0.45),
      tags=["化妆品", "膏体", "流变", "屈服应力"], sid="VS-COS-TAU-01",
      boundary=["稠度系数越 (0,500]、流动指数越 (0,1.2] 返回 0 且 ok=FALSE",
                "3K 为工程近似（真实值随屈服点测量方法差 30%）；判据用于同类产品横向比较，不作绝对值验收"],
      example="rT := FC_DL_CosmeticOintmentYieldStressCalc(40.0, 0.45, rOut, bOk);"),

    Q("FC_DL_BiomassLhvFromMoistureCalc", "DL_Process", "生物质燃料低位热值",
      ["LHV = HHV × (1 − M) − 2.443 × M（MJ/kg），M 为收到基水分质量分数。",
       "水分每升 10 个百分点，低位热值降约 1.2 MJ/kg，是生物质锅炉效率波动的首要来源。"],
      [("rHhv_MJkg", "REAL", "干基高位热值 MJ/kg"), ("rM_pct", "REAL", "收到基水分 %")],
      [("rLhv_MJkg", "REAL", "收到基低位热值 MJ/kg"), ("bOk", "BOOL", "数据有效")],
      """    rLhv_MJkg := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rHhv_MJkg <= 0.0) OR (rHhv_MJkg > 40.0) THEN
        RETURN;                            // 热值越界：不是生物质
    END_IF;
    IF (rM_pct < 0.0) OR (rM_pct > 65.0) THEN
        RETURN;                            // 水分越界：采样或烘干错
    END_IF;
    rLhv_MJkg := rHhv_MJkg * (1.0 - rM_pct / 100.0) - 2.443 * rM_pct / 100.0;   // 水分与汽化潜热扣除
    bOk := TRUE;""",
      py="rHhv_MJkg*(1.0-rM_pct/100.0)-2.443*rM_pct/100.0",
      vec=dict(rHhv_MJkg=19.5, rM_pct=35.0),
      tags=["生物质", "锅炉", "热值", "水分"], sid="VS-BIO-LHV-01",
      boundary=["干基热值越 (0,40]、水分越 [0,65] 返回 0 且 ok=FALSE",
                "2.443 MJ/kg 为 25 ℃ 水汽化潜热；若排烟温度高达 150 ℃ 仍按此扣，误差 <2%"],
      example="rL := FC_DL_BiomassLhvFromMoistureCalc(19.5, 35.0, rOut, bOk);"),

    Q("FC_DL_BiomassBoilerFuelRateCalc", "DL_Process", "生物质锅炉燃料耗量",
      ["耗量 kg/h = 蒸发量 × (h_steam − h_feed) / (η × LHV)，单位统一为 kJ 与 kg。",
       "用于校核给料螺旋能力与炉排热负荷，也是燃料单耗考核的基准。"],
      [("rSteam_kgh", "REAL", "蒸发量 kg/h"), ("rDh_kJkg", "REAL", "蒸汽与给水焓差 kJ/kg"),
       ("rEff_pct", "REAL", "锅炉热效率 %"), ("rLhv_MJkg", "REAL", "燃料低位热值 MJ/kg")],
      [("rFuel_kgh", "REAL", "燃料耗量 kg/h"), ("bOk", "BOOL", "数据有效")],
      """    rFuel_kgh := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rSteam_kgh <= 0.0) OR (rSteam_kgh > 200000.0) THEN
        RETURN;                            // 蒸发量越界
    END_IF;
    IF (rDh_kJkg <= 0.0) OR (rDh_kJkg > 3500.0) THEN
        RETURN;                            // 焓差越界
    END_IF;
    IF (rEff_pct <= 0.0) OR (rEff_pct > 100.0) THEN
        RETURN;                            // 效率越界
    END_IF;
    IF (rLhv_MJkg <= 0.0) OR (rLhv_MJkg > 40.0) THEN
        RETURN;                            // 热值越界
    END_IF;
    rFuel_kgh := rSteam_kgh * rDh_kJkg / (rEff_pct / 100.0 * rLhv_MJkg * 1000.0);   // MJ→kJ
    bOk := TRUE;""",
      py="rSteam_kgh*rDh_kJkg/(rEff_pct/100.0*rLhv_MJkg*1000.0)",
      vec=dict(rSteam_kgh=10000.0, rDh_kJkg=2600.0, rEff_pct=86.0, rLhv_MJkg=12.6),
      tags=["生物质", "锅炉", "燃料耗量", "热效率"], sid="VS-BIO-FUEL-01",
      boundary=["任一入参越界返回 0 且 ok=FALSE",
                "不含排污与吹灰损失；排污率 2% 时实际耗量再增约 1.5%"],
      example="rF := FC_DL_BiomassBoilerFuelRateCalc(10000.0, 2600.0, 86.0, 12.6, rOut, bOk);"),

    Q("FC_DL_FlywheelEnergySwingCalc", "DL_Process", "飞轮储能能量摆幅",
      ["可用能量 ΔE = 0.5 × J × (ω1² − ω2²) / 3.6e9（kWh），J 单位 kg·m²，ω 单位 rad/s。",
       "飞轮深度放电受最低转速限制，实际可用能量常仅为标称的 30~50%。"],
      [("rJ_kgm2", "REAL", "转动惯量 kg·m²"), ("rW1_rpm", "REAL", "最高转速 rpm"),
       ("rW2_rpm", "REAL", "最低转速 rpm")],
      [("rE_kWh", "REAL", "可用能量 kWh"), ("bOk", "BOOL", "数据有效")],
      """    rE_kWh := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rJ_kgm2 <= 0.0) OR (rJ_kgm2 > 5000.0) THEN
        RETURN;                            // 惯量越界
    END_IF;
    IF (rW1_rpm <= 0.0) OR (rW1_rpm > 60000.0) THEN
        RETURN;                            // 最高转速越界
    END_IF;
    IF (rW2_rpm < 0.0) OR (rW2_rpm >= rW1_rpm) THEN
        RETURN;                            // 转速区间非法
    END_IF;
    rE_kWh := 0.5 * rJ_kgm2 * (EXPT(rW1_rpm * 0.10472, 2.0) - EXPT(rW2_rpm * 0.10472, 2.0)) / 3600000.0;
    bOk := TRUE;                           // 0.10472 = 2π/60，J/s→kWh 除 3.6e6
""",
      py="0.5*rJ_kgm2*((rW1_rpm*0.10472)**2-(rW2_rpm*0.10472)**2)/3600000.0",
      vec=dict(rJ_kgm2=120.0, rW1_rpm=24000.0, rW2_rpm=12000.0),
      tags=["储能", "飞轮", "惯量", "能量"], sid="VS-FLY-E-01",
      boundary=["惯量、最高转速越界或转速区间非法返回 0 且 ok=FALSE",
                "只算转子动能，不含轴承与真空损耗；实际循环效率 85~92%"],
      example="rE := FC_DL_FlywheelEnergySwingCalc(120.0, 24000.0, 12000.0, rOut, bOk);"),

    Q("FC_DL_FlywheelRundownTimeCalc", "DL_Process", "飞轮惰走时间",
      ["惰走时间 t = J × (ω1 − ω2) / T_loss，T_loss 为等效阻力矩 N·m。",
       "惰走时间是真空度与轴承状态的综合指示，缩短 30% 通常意味着真空度劣化。"],
      [("rJ_kgm2", "REAL", "转动惯量 kg·m²"), ("rW1_rpm", "REAL", "起始转速 rpm"),
       ("rW2_rpm", "REAL", "终止转速 rpm"), ("rTloss_Nm", "REAL", "等效阻力矩 N·m")],
      [("rT_s", "REAL", "惰走时间 s"), ("bOk", "BOOL", "数据有效")],
      """    rT_s := 0.0;                           // 默认安全出口
    bOk := FALSE;
    IF (rJ_kgm2 <= 0.0) OR (rJ_kgm2 > 5000.0) THEN
        RETURN;                            // 惯量越界
    END_IF;
    IF (rW2_rpm < 0.0) OR (rW2_rpm >= rW1_rpm) THEN
        RETURN;                            // 转速区间非法
    END_IF;
    IF (rTloss_Nm <= 0.0) OR (rTloss_Nm > 1000.0) THEN
        RETURN;                            // 阻力矩越界：真空破坏或抱轴
    END_IF;
    rT_s := rJ_kgm2 * (rW1_rpm - rW2_rpm) * 0.10472 / rTloss_Nm;   // 角动量差除力矩
    bOk := TRUE;""",
      py="rJ_kgm2*(rW1_rpm-rW2_rpm)*0.10472/rTloss_Nm",
      vec=dict(rJ_kgm2=120.0, rW1_rpm=24000.0, rW2_rpm=12000.0, rTloss_Nm=8.0),
      tags=["储能", "飞轮", "惰走", "真空"], sid="VS-FLY-RUN-01",
      boundary=["惯量越界、转速区间非法、阻力矩越 (0,1000] 返回 0 且 ok=FALSE",
                "阻力矩视为常数；真实风阻随转速平方变化，低速段惰走时间会被高估约 12%"],
      example="rT := FC_DL_FlywheelRundownTimeCalc(120.0, 24000.0, 12000.0, 8.0, rOut, bOk);"),

    Q("FC_DL_AnodizeCurrentDensityCalc", "DL_Process", "阳极氧化电流设定",
      ["总电流 A = 电流密度 A/dm² × 工件总表面积 dm² × 挂具数量修正。",
       "6061 硫酸阳极氧化常用 1.5~2.0 A/dm²，密度超 2.5 易烧焦，低于 1.0 膜层疏松。"],
      [("rCd_Adm2", "REAL", "电流密度 A/dm²"), ("rArea_dm2", "REAL", "单件表面积 dm²"),
       ("rQty", "REAL", "挂具工件数")],
      [("rCurrent_A", "REAL", "整流器设定电流 A"), ("bOk", "BOOL", "数据有效")],
      """    rCurrent_A := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rCd_Adm2 <= 0.0) OR (rCd_Adm2 > 5.0) THEN
        RETURN;                            // 电流密度越界：工艺卡错
    END_IF;
    IF (rArea_dm2 <= 0.0) OR (rArea_dm2 > 500.0) THEN
        RETURN;                            // 单件面积越界
    END_IF;
    IF (rQty < 1.0) OR (rQty > 200.0) THEN
        RETURN;                            // 件数越界
    END_IF;
    rCurrent_A := rCd_Adm2 * rArea_dm2 * rQty;   // 面积×密度×件数
    bOk := TRUE;""",
      py="rCd_Adm2*rArea_dm2*rQty",
      vec=dict(rCd_Adm2=1.8, rArea_dm2=12.0, rQty=20.0),
      tags=["电镀", "阳极氧化", "电流密度", "表面处理"], sid="VS-ANO-I-01",
      boundary=["电流密度越 (0,5]、单件面积越 (0,500] dm²、件数越 [1,200] 返回 0 且 ok=FALSE",
                "按总表面积计；挂具与夹具的辅助面积（约 5~8%）未计入，量产须上调"],
      example="rI := FC_DL_AnodizeCurrentDensityCalc(1.8, 12.0, 20.0, rOut, bOk);"),

    Q("FC_DL_AnodizeFilmMassBalanceCalc", "DL_Process", "阳极氧化膜重与膜厚换算",
      ["膜厚 δ = m / (ρ × A)，ρ 取 3.0 g/cm³（阳极氧化铝），单位统一为 μm。",
       "膜重法是仲裁方法，现场膜厚仪受曲率影响，两者偏差超 15% 须以膜重复核。"],
      [("rMass_g", "REAL", "增重 g"), ("rArea_dm2", "REAL", "表面积 dm²")],
      [("rThk_um", "REAL", "膜厚 μm"), ("bOk", "BOOL", "数据有效")],
      """    rThk_um := 0.0;                        // 默认安全出口
    bOk := FALSE;
    IF (rMass_g <= 0.0) OR (rMass_g > 500.0) THEN
        RETURN;                            // 增重越界：称量或剥离错
    END_IF;
    IF (rArea_dm2 <= 0.0) OR (rArea_dm2 > 500.0) THEN
        RETURN;                            // 面积越界
    END_IF;
    rThk_um := rMass_g / (3.0 * rArea_dm2 * 100.0) * 10000.0;   // g/(g/cm3 * cm2) → cm → μm
    bOk := TRUE;""",
      py="rMass_g/(3.0*rArea_dm2*100.0)*10000.0",
      vec=dict(rMass_g=0.36, rArea_dm2=1.0),
      tags=["电镀", "阳极氧化", "膜厚", "膜重"], sid="VS-ANO-THK-01",
      boundary=["增重越 (0,500] g、面积越 (0,500] dm² 返回 0 且 ok=FALSE",
                "3.0 g/cm³ 为硫酸阳极氧化膜典型密度；草酸膜与硬质膜密度可达 3.4，需另取"],
      example="rD := FC_DL_AnodizeFilmMassBalanceCalc(0.36, 1.0, rOut, bOk);"),

    Q("FC_DL_WoodKilnDryingRateCalc", "DL_Process", "木材窑干干燥速率",
      ["干燥速率 %/h = (初含水率 − 终含水率) / 干燥时长 h。",
       "速率超 1.2 %/h 时厚板易表裂，硬阔叶材须分段降温降速，不能按平均值排程。"],
      [("rMc0_pct", "REAL", "初含水率 %"), ("rMc1_pct", "REAL", "终含水率 %"),
       ("rHours", "REAL", "干燥时长 h")],
      [("rRate_pcth", "REAL", "干燥速率 %/h"), ("bOk", "BOOL", "数据有效")],
      """    rRate_pcth := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rMc0_pct <= 0.0) OR (rMc0_pct > 200.0) THEN
        RETURN;                            // 初含水越界
    END_IF;
    IF (rMc1_pct < 0.0) OR (rMc1_pct >= rMc0_pct) THEN
        RETURN;                            // 终含水不降：窑内温湿度未建立梯度
    END_IF;
    IF (rHours <= 0.0) OR (rHours > 3000.0) THEN
        RETURN;                            // 时长越界
    END_IF;
    rRate_pcth := (rMc0_pct - rMc1_pct) / rHours;   // 平均速率
    bOk := TRUE;""",
      py="(rMc0_pct-rMc1_pct)/rHours",
      vec=dict(rMc0_pct=60.0, rMc1_pct=12.0, rHours=288.0),
      tags=["木材", "干燥", "含水率", "窑干"], sid="VS-WOOD-DRY-01",
      boundary=["初含水越 (0,200]、终含水不低于初含水、时长越 (0,3000] 返回 0 且 ok=FALSE",
                "平均速率；实际分段干燥前期快后期慢，用平均速率做开裂判据会漏判前期超速"],
      example="rR := FC_DL_WoodKilnDryingRateCalc(60.0, 12.0, 288.0, rOut, bOk);"),

    Q("FC_DL_LeatherChromeUptakeCalc", "DL_Process", "制革铬鞣吸收率",
      ["铬吸收率 = (浴液初铬 − 废液铬) / 浴液初铬 × 100%，按 Cr2O3 计。",
       "吸收率低于 75% 时废液铬超标，须延长转动或补加提碱剂，是环保达标的关键控制点。"],
      [("rCrIn_gL", "REAL", "初浴 Cr2O3 g/L"), ("rCrOut_gL", "REAL", "废液 Cr2O3 g/L")],
      [("rUptake_pct", "REAL", "铬吸收率 %"), ("bOk", "BOOL", "数据有效")],
      """    rUptake_pct := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rCrIn_gL <= 0.0) OR (rCrIn_gL > 30.0) THEN
        RETURN;                            // 初浴浓度越界
    END_IF;
    IF (rCrOut_gL < 0.0) OR (rCrOut_gL > rCrIn_gL) THEN
        RETURN;                            // 废液高于初浴：取样或分析错
    END_IF;
    rUptake_pct := (rCrIn_gL - rCrOut_gL) / rCrIn_gL * 100.0;   // 吸收率
    bOk := TRUE;""",
      py="(rCrIn_gL-rCrOut_gL)/rCrIn_gL*100.0",
      vec=dict(rCrIn_gL=8.0, rCrOut_gL=1.6),
      tags=["制革", "铬鞣", "吸收率", "环保"], sid="VS-LEA-CR-01",
      boundary=["初浴越 (0,30]、废液高于初浴返回 0 且 ok=FALSE",
                "以浓度比替代铬总量比，忽略带出液与皮革增重，误差 2~4%；达标判定须用总量法"],
      example="rU := FC_DL_LeatherChromeUptakeCalc(8.0, 1.6, rOut, bOk);"),
]
