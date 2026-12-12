# -*- coding: utf-8 -*-
"""R180 班3 · E1b 包：冶金/热处理/电力/光伏/矿山 15 件"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_SinterStrandSpeedCalc", "DL_Process", "烧结机机速",
      ["机速 = 产量 / (60 × 台车宽 × 料层高 × 堆密度 × 成品率)，m/min。",
       "机速与料层是烧结的两大手柄，机速过快使成品率与转鼓强度双降。"],
      [("rQ_tph", "REAL", "烧结矿产量 t/h"), ("rW_m", "REAL", "台车宽度 m"),
       ("rH_m", "REAL", "料层高度 m"), ("rRho_thm3", "REAL", "混合料堆密度 t/m³"),
       ("rYield_pct", "REAL", "成品率 %")],
      [("rV_mpm", "REAL", "机速 m/min"), ("bOk", "BOOL", "数据有效")],
      """    rV_mpm := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rW_m <= 0.0) OR (rH_m <= 0.0) THEN
        RETURN;                            // 台车宽或料层高非正：设备参数缺失
    END_IF;
    IF (rRho_thm3 <= 0.0) OR (rYield_pct <= 0.0) THEN
        RETURN;                            // 堆密度或成品率非正
    END_IF;
    rV_mpm := rQ_tph / (60.0 * rW_m * rH_m * rRho_thm3 * rYield_pct / 100.0);   // 机速
    IF (rV_mpm < 0.5) OR (rV_mpm > 6.0) THEN
        rV_mpm := 0.0;                     // 越 [0.5,6]：配料或计量错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rQ_tph/(60.0*rW_m*rH_m*rRho_thm3*rYield_pct/100.0)",
      vec=dict(rQ_tph=400.0, rW_m=3.5, rH_m=0.7, rRho_thm3=1.9, rYield_pct=75.0),
      tags=["冶金", "烧结机", "机速"], sid="VS-SINT-SPEED-01",
      boundary=["台车宽/料层高/堆密度/成品率非正返回 0 且 ok=FALSE；机速越 [0.5,6] m/min 判错",
                "堆密度按混合料湿基；用干基会使机速虚高 6~10%"],
      example="rV := FC_DL_SinterStrandSpeedCalc(400.0, 3.5, 0.7, 1.9, 75.0, rOut, bOk);"),

    Q("FC_DL_BlastFurnaceRacewayAdiabaticCalc", "DL_Process", "风口前理论燃烧温度",
      ["T = (Q碳 + Q鼓风 − Q分解) / (V煤气 × cp)，输出 °C；是炉缸热状态的直接判据。",
       "理论燃烧温度低于 2000 °C 时炉缸易堆积，高于 2400 °C 则风口易熔损。"],
      [("rQc_kJ", "REAL", "碳燃烧放热 kJ/t"), ("rQb_kJ", "REAL", "鼓风带入显热 kJ/t"),
       ("rQd_kJ", "REAL", "水分与碳酸盐分解热 kJ/t"), ("rVgas_Nm3", "REAL", "煤气量 Nm³/t"),
       ("rCp_kJNm3K", "REAL", "煤气平均比热 kJ/(Nm³·K)")],
      [("rT_C", "REAL", "理论燃烧温度 °C"), ("bOk", "BOOL", "数据有效")],
      """    rT_C := 0.0;                           // 默认出口
    bOk := FALSE;
    IF (rVgas_Nm3 <= 0.0) OR (rCp_kJNm3K <= 0.0) THEN
        RETURN;                            // 煤气量或比热非正：物料平衡缺失
    END_IF;
    IF (rQc_kJ + rQb_kJ - rQd_kJ) <= 0.0 THEN
        RETURN;                            // 净热非正：分解热录入过大
    END_IF;
    rT_C := (rQc_kJ + rQb_kJ - rQd_kJ) / (rVgas_Nm3 * rCp_kJNm3K);   // 理论燃烧温度
    IF (rT_C > 3000.0) THEN
        rT_C := 0.0;                       // 超 3000 °C：比热或煤气量错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="(rQc_kJ+rQb_kJ-rQd_kJ)/(rVgas_Nm3*rCp_kJNm3K)",
      vec=dict(rQc_kJ=2500000.0, rQb_kJ=800000.0, rQd_kJ=150000.0, rVgas_Nm3=900.0, rCp_kJNm3K=1.55),
      tags=["冶金", "高炉", "风口", "绝热燃烧"], sid="VS-BF-RACEWAY-01",
      boundary=["煤气量或比热非正、净热非正返回 0 且 ok=FALSE；结果超 3000 °C 判参数错",
                "为绝热理论值，不含炉缸散热与渣铁吸热；实测炉腹温度比它低 300~500 °C"],
      example="rT := FC_DL_BlastFurnaceRacewayAdiabaticCalc(2.5E6, 8.0E5, 1.5E5, 900.0, 1.55, rOut, bOk);"),

    Q("FC_DL_CasterMoldOscillationCalc", "DL_Process", "结晶器最大振动速度",
      ["v_max = π × 振幅 × 频率 / 1000，m/min；负滑脱率 NSR = (v_max − v_cast)/v_cast。",
       "NSR 落在 10~25% 才既脱模又不卷渣，振幅频率配错直接出纵裂。"],
      [("rStroke_mm", "REAL", "振幅（半行程） mm"), ("rFreq_cpm", "REAL", "频率 次/min"),
       ("rVcast_mpm", "REAL", "拉速 m/min")],
      [("rVmax_mpm", "REAL", "最大振动速度 m/min"), ("rNsr_pct", "REAL", "负滑脱率 %"),
       ("bOk", "BOOL", "数据有效")],
      """    rVmax_mpm := 0.0;                      // 默认出口
    rNsr_pct := 0.0;
    bOk := FALSE;
    IF (rStroke_mm <= 0.0) OR (rFreq_cpm <= 0.0) THEN
        RETURN;                            // 振幅或频率非正：振动台参数缺失
    END_IF;
    IF rVcast_mpm <= 0.0 THEN
        RETURN;                            // 拉速为零：停机状态
    END_IF;
    rVmax_mpm := 3.14159265358979 * rStroke_mm * rFreq_cpm / 1000.0;   // 最大振速
    rNsr_pct := 100.0 * (rVmax_mpm - rVcast_mpm) / rVcast_mpm;         // 负滑脱率
    bOk := TRUE;""",
      py="100.0*(math.pi*rStroke_mm*rFreq_cpm/1000.0-rVcast_mpm)/rVcast_mpm",
      vec=dict(rStroke_mm=4.0, rFreq_cpm=120.0, rVcast_mpm=1.0),
      tags=["冶金", "连铸", "结晶器", "振动"], sid="VS-CAST-OSC-01",
      boundary=["振幅/频率/拉速非正返回 0 且 ok=FALSE",
                "振幅按半行程（±）计；用全行程会把振速算大一倍、NSR 直接翻倍"],
      example="rV := FC_DL_CasterMoldOscillationCalc(4.0, 120.0, 1.0, rVmax, rNsr, bOk);"),

    Q("FC_DL_HotStripCoilingTempCalc", "DL_Process", "热轧卷取温度",
      ["卷取温度 = 终轧温度 − 水冷温降，温降 = 水量×4.1868e3×ΔT水/(质量流×cp钢)，cp 取 0.46 kJ/(kg·K)。",
       "卷取温度决定铁素体晶粒与析出，偏差 20 °C 即改变整卷屈服强度。"],
      [("rFinT_C", "REAL", "终轧温度 °C"), ("rWater_m3h", "REAL", "冷却水量 m³/h"),
       ("rMass_kgh", "REAL", "带钢质量流量 kg/h"), ("rDtw_C", "REAL", "冷却水温升 °C")],
      [("rCoilT_C", "REAL", "卷取温度 °C"), ("bOk", "BOOL", "数据有效")],
      """    rCoilT_C := 0.0;                        // 默认出口
    bOk := FALSE;
    IF rMass_kgh <= 0.0 THEN
        RETURN;                            // 无带钢流量：轧线空过
    END_IF;
    IF (rWater_m3h < 0.0) OR (rWater_m3h > 12000.0) THEN
        RETURN;                            // 水量越界：阀门或流量计故障
    END_IF;
    IF (rDtw_C <= 0.0) OR (rDtw_C > 60.0) THEN
        RETURN;                            // 水温升越界
    END_IF;
    rCoilT_C := rFinT_C - rWater_m3h * 4.1868E3 * rDtw_C / (rMass_kgh * 0.46);   // 卷取温度
    IF (rCoilT_C < 200.0) THEN
        rCoilT_C := 0.0;                   // 低于 200 °C：已过冷，参数错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rFinT_C-rWater_m3h*4.1868e3*rDtw_C/(rMass_kgh*0.46)",
      vec=dict(rFinT_C=880.0, rWater_m3h=400.0, rMass_kgh=300000.0, rDtw_C=20.0),
      tags=["冶金", "轧制", "卷取", "温度"], sid="VS-HSM-COIL-01",
      boundary=["带钢流量非正、水量越 [0,12000] m³/h、水温升越 (0,60] 返回 0 且 ok=FALSE",
                "只算水冷温降；未计空冷与除鳞水，实测卷取温度比本值低 10~25 °C"],
      example="rT := FC_DL_HotStripCoilingTempCalc(880.0, 400.0, 300000.0, 20.0, rOut, bOk);"),

    Q("FC_DL_FoundrySandBondRatioCalc", "DL_Process", "型砂粘结剂加入量",
      ["加入量 % = 目标抗压强度 / 单位加入量强度贡献，按树脂砂实测强度曲线线性段折算。",
       "加入量每高 0.1% 发气量升 1.5 mL/g，铸件气孔随之上升。"],
      [("rTarget_kPa", "REAL", "目标抗压强度 kPa"), ("rEff_kPa_pct", "REAL", "每 1% 加入量强度 kPa")],
      [("rRatio_pct", "REAL", "粘结剂加入量 %"), ("bOk", "BOOL", "数据有效")],
      """    rRatio_pct := 0.0;                     // 默认出口
    bOk := FALSE;
    IF rTarget_kPa <= 0.0 THEN
        RETURN;                            // 目标强度非正：工艺卡缺失
    END_IF;
    IF (rEff_kPa_pct < 200.0) OR (rEff_kPa_pct > 3000.0) THEN
        RETURN;                            // 强度贡献越界：树脂牌号错
    END_IF;
    rRatio_pct := rTarget_kPa / rEff_kPa_pct;   // 加入量
    IF (rRatio_pct < 0.5) OR (rRatio_pct > 3.0) THEN
        rRatio_pct := 0.0;                 // 越 [0.5,3.0]%：超出线性段
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rTarget_kPa/rEff_kPa_pct",
      vec=dict(rTarget_kPa=1400.0, rEff_kPa_pct=1100.0),
      tags=["铸造", "型砂", "粘结剂"], sid="VS-FOUND-SAND-01",
      boundary=["目标强度非正、强度贡献越 [200,3000] 返回 0 且 ok=FALSE",
                "仅在线性段有效（本件限 0.5~3.0%）；超 3% 后强度曲线饱和，须查实测曲线"],
      example="rR := FC_DL_FoundrySandBondRatioCalc(1400.0, 1100.0, rOut, bOk);"),

    Q("FC_DL_HeatTreatCarbonPotentialCalc", "DL_Process", "渗碳碳势计算",
      ["由 2CO ⇌ C + CO2 平衡：aC = K·(CO%)²/CO2%，K 为给定温度下的平衡常数。",
       "碳势是渗碳层深的第一手柄，氧探头毫伏只是它的间接表征。"],
      [("rK", "REAL", "平衡常数 K（按炉温查表）"), ("rCO_pct", "REAL", "炉气 CO %"),
       ("rCO2_pct", "REAL", "炉气 CO2 %")],
      [("rCp_pct", "REAL", "碳势 %C"), ("bOk", "BOOL", "数据有效")],
      """    rCp_pct := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rCO_pct < 10.0) OR (rCO_pct > 30.0) THEN
        RETURN;                            // CO 越界：气氛分析错或载气中断
    END_IF;
    IF (rCO2_pct <= 0.0) OR (rCO2_pct > 2.0) THEN
        RETURN;                            // CO2 越界：红外分析仪漂移
    END_IF;
    IF (rK <= 0.0) OR (rK > 1.0) THEN
        RETURN;                            // 平衡常数越界：炉温查表错
    END_IF;
    rCp_pct := rK * rCO_pct * rCO_pct / rCO2_pct / 100.0;   // 碳势
    IF (rCp_pct > 2.0) THEN
        rCp_pct := 0.0;                    // 超 2.0%C：会析出碳黑
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rK*rCO_pct**2/rCO2_pct/100.0",
      vec=dict(rK=0.1, rCO_pct=20.0, rCO2_pct=0.4),
      tags=["热处理", "渗碳", "碳势"], sid="VS-HT-CP-01",
      boundary=["CO 越 [10,30]%、CO2 越 (0,2]%、K 越 (0,1] 返回 0 且 ok=FALSE",
                "K 随炉温变化，必须在 900~930 °C 区间查表取值；跨温区套用 K 会使碳势偏 0.1~0.2%C"],
      example="rCp := FC_DL_HeatTreatCarbonPotentialCalc(0.1, 20.0, 0.4, rOut, bOk);"),

    Q("FC_DL_InductionQuenchPowerCalc", "DL_Process", "感应淬火功率",
      ["功率 = 加热面积 × 功率密度 / 效率，kW；功率密度按频率与层深选取。",
       "功率密度不足则层深不达标，过高则表面过热甚至烧熔。"],
      [("rArea_cm2", "REAL", "有效加热面积 cm²"), ("rPD_kWcm2", "REAL", "功率密度 kW/cm²"),
       ("rEff", "REAL", "感应器效率 0~1")],
      [("rP_kW", "REAL", "中频/高频功率 kW"), ("bOk", "BOOL", "数据有效")],
      """    rP_kW := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rArea_cm2 <= 0.0 THEN
        RETURN;                            // 面积非正：感应器图纸缺失
    END_IF;
    IF (rPD_kWcm2 < 0.05) OR (rPD_kWcm2 > 3.0) THEN
        RETURN;                            // 功率密度越界：工艺参数错
    END_IF;
    IF (rEff <= 0.3) OR (rEff > 1.0) THEN
        RETURN;                            // 效率越界：感应器短路或耦合差
    END_IF;
    rP_kW := rArea_cm2 * rPD_kWcm2 / rEff;   // 功率
    bOk := TRUE;""",
      py="rArea_cm2*rPD_kWcm2/rEff",
      vec=dict(rArea_cm2=300.0, rPD_kWcm2=0.5, rEff=0.8),
      tags=["热处理", "感应", "淬火", "功率"], sid="VS-IH-PWR-01",
      boundary=["面积非正、功率密度越 [0.05,3.0]、效率越 (0.3,1] 返回 0 且 ok=FALSE",
                "为感应器输出功率；电源容量须再按 0.9 功率因数与 0.95 变压器效率放大"],
      example="rP := FC_DL_InductionQuenchPowerCalc(300.0, 0.5, 0.8, rOut, bOk);"),

    Q("FC_DL_GalvanizingCoatingWeightCalc", "DL_Process", "连续镀锌锌层重量",
      ["双面锌层重量 = 锌耗 × 1000 / (带宽 × 线速 × 60 × 2)，g/m²；用于校核气刀设定。",
       "锌层每超 10 g/m²，吨钢锌耗升约 8 kg，是镀锌线最直接的降本点。"],
      [("rZinc_kgh", "REAL", "锌锅锌耗 kg/h"), ("rW_m", "REAL", "带钢宽度 m"),
       ("rV_mpm", "REAL", "机组线速 m/min")],
      [("rCoat_gm2", "REAL", "双面锌层重量 g/m²"), ("bOk", "BOOL", "数据有效")],
      """    rCoat_gm2 := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rW_m <= 0.0) OR (rV_mpm <= 0.0) THEN
        RETURN;                            // 带钢宽或线速非正：停机状态
    END_IF;
    IF rZinc_kgh < 0.0 THEN
        RETURN;                            // 负锌耗：称重反号
    END_IF;
    rCoat_gm2 := rZinc_kgh * 1000.0 / (rW_m * rV_mpm * 60.0 * 2.0);   // 双面锌层
    IF rCoat_gm2 > 600.0 THEN
        rCoat_gm2 := 0.0;                  // 超 600 g/m²：超出气刀可控范围
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rZinc_kgh*1000.0/(rW_m*rV_mpm*60.0*2.0)",
      vec=dict(rZinc_kgh=800.0, rW_m=1.2, rV_mpm=100.0),
      tags=["冶金", "镀锌", "锌层", "重量"], sid="VS-CGL-COAT-01",
      boundary=["带宽或线速非正、锌耗为负返回 0 且 ok=FALSE；结果超 600 g/m² 判超气刀范围",
                "分母含 2 为双面均分；单面牌号（如 Z275 标双面合计）须按标准定义分别处理"],
      example="rC := FC_DL_GalvanizingCoatingWeightCalc(800.0, 1.2, 100.0, rOut, bOk);"),

    Q("FC_DL_AnodizingFilmThicknessCalc", "DL_Process", "阳极氧化膜厚",
      ["膜厚 = 电流密度 × 时间 × 0.33 × 效率，μm；0.33 为 μm/(A·min·dm⁻²) 经验系数。",
       "膜厚每差 1 μm，封孔后耐蚀性差一档，建筑型材按 μ 计价。"],
      [("rCD_Adm2", "REAL", "电流密度 A/dm²"), ("rT_min", "REAL", "氧化时间 min"),
       ("rEff", "REAL", "成膜效率 0~1")],
      [("rThk_um", "REAL", "膜厚 μm"), ("bOk", "BOOL", "数据有效")],
      """    rThk_um := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rCD_Adm2 <= 0.0) OR (rCD_Adm2 > 4.0) THEN
        RETURN;                            // 电流密度越界：整流设定错（烧焦风险）
    END_IF;
    IF rT_min <= 0.0 THEN
        RETURN;                            // 时间为零：槽未通电
    END_IF;
    IF (rEff <= 0.3) OR (rEff > 1.0) THEN
        RETURN;                            // 效率越界：槽液温度或浓度失控
    END_IF;
    rThk_um := rCD_Adm2 * rT_min * 0.33 * rEff;   // 膜厚
    IF rThk_um > 40.0 THEN
        rThk_um := 0.0;                    // 超 40 μm：硬质氧化工况，本系数不适用
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rCD_Adm2*rT_min*0.33*rEff",
      vec=dict(rCD_Adm2=1.5, rT_min=30.0, rEff=0.9),
      tags=["电镀", "阳极氧化", "膜厚"], sid="VS-ANOD-01",
      boundary=["电流密度越 (0,4] A/dm²、时间为非正、效率越 (0.3,1] 返回 0 且 ok=FALSE",
                "0.33 系数适用于硫酸法建筑氧化；硬质氧化系数 0.25，草酸法须重标定"],
      example="rD := FC_DL_AnodizingFilmThicknessCalc(1.5, 30.0, 0.9, rOut, bOk);"),

    Q("FC_DL_BatteryFormationCapacityCalc", "DL_Process", "电芯化成时间",
      ["化成时间 = 额定容量 / 化成电流 × 折返系数，h；折返系数含 SEI 成膜与静置。",
       "化成时间不足则 SEI 不致密，循环 200 周后容量跳水。"],
      [("rCap_Ah", "REAL", "额定容量 Ah"), ("rI_A", "REAL", "化成电流 A"),
       ("rFactor", "REAL", "折返系数（含静置）")],
      [("rT_h", "REAL", "化成时间 h"), ("bOk", "BOOL", "数据有效")],
      """    rT_h := 0.0;                           // 默认出口
    bOk := FALSE;
    IF rCap_Ah <= 0.0 THEN
        RETURN;                            // 容量非正：电芯条码未绑定
    END_IF;
    IF rI_A <= 0.0 THEN
        RETURN;                            // 电流非正：通道未启动
    END_IF;
    IF (rFactor < 1.0) OR (rFactor > 1.5) THEN
        RETURN;                            // 折返系数越界：工艺卡错
    END_IF;
    rT_h := rCap_Ah / rI_A * rFactor;      // 化成时间
    IF rT_h > 48.0 THEN
        rT_h := 0.0;                       // 超 48 h：倍率过低或容量录错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rCap_Ah/rI_A*rFactor",
      vec=dict(rCap_Ah=50.0, rI_A=5.0, rFactor=1.15),
      tags=["锂电", "化成", "容量"], sid="VS-LIB-FORM-01",
      boundary=["容量或电流非正、折返系数越 [1,1.5] 返回 0 且 ok=FALSE；结果超 48 h 判参数错",
                "折返系数含化成后静置；只算恒流段时间会漏掉 15~20% 工艺时长"],
      example="rT := FC_DL_BatteryFormationCapacityCalc(50.0, 5.0, 1.15, rOut, bOk);"),

    Q("FC_DL_PvModuleHotSpotLossCalc", "DL_Process", "光伏组件热斑温升",
      ["热斑温升 ΔT = P_耗散 / (h × A)，h 为综合换热系数，A 为电池片面积 m²。",
       "ΔT 超 80 K 会烧穿背板；旁路二极管失效是热斑的第一诱因。"],
      [("rP_W", "REAL", "被遮挡电池耗散功率 W"), ("rH_Wm2K", "REAL", "综合换热系数 W/(m²·K)"),
       ("rA_m2", "REAL", "电池片面积 m²")],
      [("rDT_K", "REAL", "热斑温升 K"), ("bOk", "BOOL", "数据有效")],
      """    rDT_K := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rH_Wm2K <= 0.0) OR (rA_m2 <= 0.0) THEN
        RETURN;                            // 换热系数或面积非正：组件规格缺失
    END_IF;
    IF rP_W < 0.0 THEN
        RETURN;                            // 负功率：非遮挡工况
    END_IF;
    rDT_K := rP_W / (rH_Wm2K * rA_m2);     // 温升
    IF rDT_K > 200.0 THEN
        rDT_K := 0.0;                      // 超 200 K：已超出物理可能
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rP_W/(rH_Wm2K*rA_m2)",
      vec=dict(rP_W=20.0, rH_Wm2K=15.0, rA_m2=0.024),
      tags=["光伏", "热斑", "损耗"], sid="VS-PV-HOTSPOT-01",
      boundary=["换热系数或面积非正、功率为负返回 0 且 ok=FALSE；温升超 200 K 判参数错",
                "换热系数取背板+边框综合值（12~18）；只取自然对流 8 会把温升算高一倍"],
      example="rDT := FC_DL_PvModuleHotSpotLossCalc(20.0, 15.0, 0.024, rOut, bOk);"),

    Q("FC_DL_WindTurbineCpCalc", "DL_Process", "风电机组功率系数",
      ["Cp = P / (0.5·ρ·A·v³)，ρ 取 1.225 kg/m³；Cp 上限 0.593（贝兹极限）。",
       "Cp 掉出 0.40~0.48 区间，先查桨距角标定与叶尖速比，而非发电机。"],
      [("rP_kW", "REAL", "有功功率 kW"), ("rA_m2", "REAL", "扫掠面积 m²"),
       ("rV_ms", "REAL", "轮毂高度风速 m/s")],
      [("rCp", "REAL", "功率系数"), ("bOk", "BOOL", "数据有效")],
      """    rCp := 0.0;                            // 默认出口
    bOk := FALSE;
    IF rA_m2 <= 0.0 THEN
        RETURN;                            // 扫掠面积非正：机型参数缺失
    END_IF;
    IF (rV_ms < 3.0) OR (rV_ms > 25.0) THEN
        RETURN;                            // 风速越 [3,25]：非发电工况
    END_IF;
    IF rP_kW < 0.0 THEN
        RETURN;                            // 负功率：偏航或变流器异常
    END_IF;
    rCp := rP_kW * 1000.0 / (0.5 * 1.225 * rA_m2 * rV_ms * rV_ms * rV_ms);   // 功率系数
    IF rCp > 0.593 THEN
        rCp := 0.0;                        // 超贝兹极限：风速或功率口径错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rP_kW*1000.0/(0.5*1.225*rA_m2*rV_ms**3)",
      vec=dict(rP_kW=2000.0, rA_m2=7854.0, rV_ms=11.0),
      tags=["风电", "功率系数", "叶尖速比"], sid="VS-WT-CP-01",
      boundary=["扫掠面积非正、风速越 [3,25] m/s、功率为负返回 0 且 ok=FALSE",
                "空气密度按 1.225；高原场 1.05 时必须改常数，否则 Cp 偏高 15%"],
      example="rCp := FC_DL_WindTurbineCpCalc(2000.0, 7854.0, 11.0, rOut, bOk);"),

    Q("FC_DL_SubstationGroundGridCalc", "DL_Process", "接地网地电位升",
      ["地电位升 GPR = 故障电流 × 接地电阻，V；接触/跨步电压须另乘网孔系数。",
       "GPR 超 5 kV 即须校核二次电缆绝缘与通信隔离。"],
      [("rIf_kA", "REAL", "单相接地故障电流 kA"), ("rRg_ohm", "REAL", "接地网电阻 Ω")],
      [("rGpr_V", "REAL", "地电位升 V"), ("bOk", "BOOL", "数据有效")],
      """    rGpr_V := 0.0;                         // 默认出口
    bOk := FALSE;
    IF (rIf_kA <= 0.0) OR (rIf_kA > 63.0) THEN
        RETURN;                            // 故障电流越界：短路计算表缺失
    END_IF;
    IF (rRg_ohm <= 0.0) OR (rRg_ohm > 10.0) THEN
        RETURN;                            // 接地电阻越界：变电站地网不合格
    END_IF;
    rGpr_V := rIf_kA * 1000.0 * rRg_ohm;   // 地电位升
    bOk := TRUE;""",
      py="rIf_kA*1000.0*rRg_ohm",
      vec=dict(rIf_kA=20.0, rRg_ohm=0.5),
      tags=["配电", "接地网", "电位"], sid="VS-GRID-GPR-01",
      boundary=["故障电流越 (0,63] kA、接地电阻越 (0,10] Ω 返回 0 且 ok=FALSE",
                "GPR 不是接触电压；接触电压还须乘网孔系数与表面层衰减，本件不替代安全校核"],
      example="rG := FC_DL_SubstationGroundGridCalc(20.0, 0.5, rOut, bOk);"),

    Q("FC_DL_MineHoistSkipLoadCalc", "DL_Process", "提升机静张力",
      ["静张力 = (有效载荷 + 容器自重) × 9.81 / 1000，kN；是钢丝绳选型与制动校核的输入。",
       "静张力超绳端载荷规定值即为重大隐患，必须立即降载。"],
      [("rLoad_kg", "REAL", "有效载荷 kg"), ("rSkip_kg", "REAL", "容器自重 kg")],
      [("rF_kN", "REAL", "静张力 kN"), ("bOk", "BOOL", "数据有效")],
      """    rF_kN := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rLoad_kg < 0.0) OR (rSkip_kg <= 0.0) THEN
        RETURN;                            // 载荷为负或容器自重非正：称重异常
    END_IF;
    rF_kN := (rLoad_kg + rSkip_kg) * 9.81 / 1000.0;   // 静张力
    IF rF_kN > 2000.0 THEN
        rF_kN := 0.0;                      // 超 2000 kN：超出单绳/单斗常规容量
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="(rLoad_kg+rSkip_kg)*9.81/1000.0",
      vec=dict(rLoad_kg=12000.0, rSkip_kg=9000.0),
      tags=["矿山", "提升机", "载荷"], sid="VS-MINE-HOIST-01",
      boundary=["载荷为负、容器自重非正返回 0 且 ok=FALSE；静张力超 2000 kN 判超容量",
                "只算静张力，未含加速度惯性力与绳自重；动态系数须另乘 1.15~1.3"],
      example="rF := FC_DL_MineHoistSkipLoadCalc(12000.0, 9000.0, rOut, bOk);"),

    Q("FC_DL_TransformerEmergencyLoadCalc", "DL_Process", "变压器应急过载允许时间",
      ["按绝缘老化 6 K 法则：允许时间 = 基准时间 / 2^(Δθ/6)，Δθ 为超出额定温升的增量。",
       "应急过载必须计时退出，靠值班员盯表是事故高发点。"],
      [("rTau_min", "REAL", "基准允许时间 min"), ("rDTheta_K", "REAL", "超额定温升 K")],
      [("rTAllow_min", "REAL", "允许过载时间 min"), ("bOk", "BOOL", "数据有效")],
      """    rTAllow_min := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rTau_min <= 0.0) OR (rTau_min > 600.0) THEN
        RETURN;                            // 基准时间越界：铭牌数据缺失
    END_IF;
    IF (rDTheta_K < 0.0) OR (rDTheta_K > 30.0) THEN
        RETURN;                            // 温升增量越界：温度传感器故障
    END_IF;
    rTAllow_min := rTau_min / EXPT(2.0, rDTheta_K / 6.0);   // 允许时间
    bOk := TRUE;""",
      py="rTau_min/2.0**(rDTheta_K/6.0)",
      vec=dict(rTau_min=180.0, rDTheta_K=12.0),
      tags=["电力", "变压器", "应急负载"], sid="VS-TR-EMERG-01",
      boundary=["基准时间越 (0,600] min、温升增量越 [0,30] K 返回 0 且 ok=FALSE",
                "6 K 法则对应 A 级绝缘；使用高温绝缘油时应按厂家老化曲线替代，不可沿用"],
      example="rT := FC_DL_TransformerEmergencyLoadCalc(180.0, 12.0, rOut, bOk);"),
]
