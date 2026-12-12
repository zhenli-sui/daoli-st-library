# -*- coding: utf-8 -*-
"""R179 登记：按三路径写 origin.mode，自动算复杂度/T2/去重。"""
import json, io, os, re, datetime

LIB = r"C:\Library"
REG = os.path.join(LIB, "INDEX_REGISTRY.json")

C_SCEN = [
    # (name, cat, tags)
    ("FC_DL_CDUOverheadRefluxCalc", "DL_Process", ["常减压", "回流比", "crude-distillation"]),
    ("FC_DL_FCCCatOilRatioCalc", "DL_Process", ["催化裂化", "fcc", "剂油比"]),
    ("FC_DL_HydrogenRecyclePurityChk", "DL_Process", ["加氢", "循环氢", "h2-purity"]),
    ("FC_DL_DelayCokeDrumLevelCalc", "DL_Process", ["延迟焦化", "生焦", "coke-drum"]),
    ("FC_DL_ClausAirDemandRatioCalc", "DL_Process", ["硫回收", "claus", "配风"]),
    ("FC_DL_BoilerDrum3ElemFeedCalc", "DL_Process", ["锅炉", "三冲量", "汽包水位"]),
    ("FC_DL_CondenserTerminalDiffCalc", "DL_Process", ["凝汽器", "端差", "condenser"]),
    ("FC_DL_StatorWindingThermalLimitCalc", "DL_Process", ["发电机", "反时限", "thermal"]),
    ("FC_DL_PrimaryFreqDroopChk", "DL_Process", ["一次调频", "不等率", "droop"]),
    ("FC_DL_BlackStartBusVoltChk", "DL_Process", ["黑启动", "母线电压", "black-start"]),
    ("FC_DL_TransformerHotSpotCalc", "DL_Process", ["变压器", "热点温度", "hotspot"]),
    ("FC_DL_BusbarDiffRestraintCalc", "DL_Process", ["母差", "制动比", "busbar"]),
    ("FC_DL_DistanceZoneImpedanceChk", "DL_Process", ["距离保护", "多边形", "impedance"]),
    ("FC_DL_UFLSStageTripChk", "DL_Process", ["低频减载", "轮次", "ufls"]),
    ("FC_DL_CableAmpacityCorrCalc", "DL_Process", ["电缆", "载流量", "correction"]),
    ("FC_DL_BlastFurnaceGasUtilCalc", "DL_Process", ["高炉", "煤气利用率", "blast-furnace"]),
    ("FC_DL_ConverterEndpointCVCalc", "DL_Process", ["转炉", "终点碳温", "bof"]),
    ("FC_DL_ContinuousCastSecWaterCalc", "DL_Process", ["连铸", "二冷", "specific-water"]),
    ("FC_DL_ReheatFurnaceDischargeTempCalc", "DL_Process", ["加热炉", "出炉温度", "reheat"]),
    ("FC_DL_RollingForceEst", "DL_Process", ["轧制力", "变形抗力", "rolling"]),
    ("FC_DL_BallMillCirculatingLoadCalc", "DL_Process", ["球磨机", "循环负荷", "ball-mill"]),
    ("FC_DL_FlotationReagentDosageCalc", "DL_Process", ["浮选", "药剂单耗", "flotation"]),
    ("FC_DL_ThickenerUnderflowDensityCalc", "DL_Process", ["浓密机", "底流浓度", "thickener"]),
    ("FC_DL_TailingsBeachLengthChk", "DL_Process", ["尾矿库", "干滩长度", "tailings"]),
    ("FC_DL_VrmSeparatorSpeedCalc", "DL_Process", ["立磨", "选粉机", "vrm"]),
    ("FC_DL_ClinkerCoolerAirCalc", "DL_Process", ["篦冷机", "冷却风量", "clinker"]),
    ("FC_DL_SiloGrainTempRiseChk", "DL_Process", ["粮仓", "温升", "grain"]),
    ("FC_DL_PumpStationOptimalSpeedCalc", "DL_Process", ["泵站", "调速", "affinity-law"]),
    ("FC_DL_CoagulantDoseJarTestCalc", "DL_Process", ["混凝", "投加量", "jar-test"]),
    ("FC_DL_FilterBackwashIntensityCalc", "DL_Process", ["滤池", "反冲洗", "backwash"]),
    ("FC_DL_SludgeCakeMoistureCalc", "DL_Process", ["污泥", "含水率", "dewatering"]),
    ("FC_DL_PipeHazenWilliamsCalc", "DL_Process", ["管网", "摩阻", "hazen-williams"]),
    ("FC_DL_ChlorineDecayCalc", "DL_Process", ["余氯", "衰减", "chlorine"]),
    ("FC_DL_MembraneFluxTmpChk", "DL_Process", ["膜通量", "跨膜压差", "mbr"]),
    ("FC_DL_ChillerCopCalc", "DL_Process", ["冷水机组", "cop", "chiller"]),
    ("FC_DL_CoolingTowerApproachCalc", "DL_Process", ["冷却塔", "逼近度", "approach"]),
    ("FC_DL_AhuReheatDemandCalc", "DL_Process", ["空调箱", "再热", "ahu"]),
    ("FC_DL_CleanroomAchChk", "DL_Process", ["洁净室", "换气次数", "cleanroom"]),
    ("FC_DL_HeatExchStationCurveCalc", "DL_Process", ["换热站", "气候补偿", "curve"]),
    ("FC_DL_PasteurizationPUCalc", "DL_Process", ["巴氏杀菌", "pu值", "pasteurization"]),
    ("FC_DL_SterilizerF0Calc", "DL_Process", ["灭菌", "f0值", "sterilize"]),
    ("FC_DL_FermenterKlaEst", "DL_Process", ["发酵", "kla", "oxygen-transfer"]),
    ("FC_DL_CentrifugeSepFactorCalc", "DL_Process", ["离心", "分离因数", "centrifuge"]),
    ("FC_DL_SprayDryOutletMoistCalc", "DL_Process", ["喷雾干燥", "含水率", "spray-dry"]),
    ("FC_DL_TabletHardnessPressCalc", "DL_Process", ["压片", "硬度", "tablet"]),
    ("FC_DL_LyophilSublimationEndChk", "DL_Process", ["冻干", "升华终点", "lyophilize"]),
    ("FC_DL_BrewDiacetylRestChk", "DL_Process", ["啤酒", "双乙酰", "diacetyl"]),
    ("FC_DL_UhtHoldingTubeCalc", "DL_Process", ["uht", "保温管", "holding-tube"]),
    ("FC_DL_AsrsStackerCapacityCalc", "DL_Device", ["立体库", "堆垛机", "asrs"]),
    ("FC_DL_AgvBatterySwapChk", "DL_Device", ["agv", "续航", "battery"]),
    ("FC_DL_CrossbeltSorterBalanceCalc", "DL_Device", ["交叉带", "分拣", "sorter"]),
    ("FC_DL_QuayCraneCycleCalc", "DL_Device", ["岸桥", "循环时间", "quay-crane"]),
    ("FC_DL_ReeferCoolDemandCalc", "DL_Device", ["冷藏箱", "冷量", "reefer"]),
    ("FC_DL_PalletPatternUtilCalc", "DL_Device", ["码垛", "利用率", "pallet"]),
    ("FC_DL_ShrinkFilmTensionCalc", "DL_Device", ["缠膜", "张力", "shrink-film"]),
    ("FC_DL_CartonCompressionChk", "DL_Device", ["纸箱", "抗压", "mccee"]),
    ("FC_DL_LabelerRegisterChk", "DL_Device", ["贴标", "套准", "labeler"]),
    ("FC_DL_FillerLevelConsistChk", "DL_Device", ["灌装", "cpk", "filler"]),
    ("FC_DL_CapperTorqueCalc", "DL_Device", ["旋盖", "扭矩", "capper"]),
    ("FC_DL_ColdChainMktCalc", "DL_Device", ["冷链", "mkt", "excursion"]),
    ("FC_DL_ElevatorRopeSlipChk", "DL_Motion", ["电梯", "曳引滑移", "rope-slip"]),
    ("FC_DL_EscalatorHandrailSyncChk", "DL_Motion", ["扶梯", "扶手带", "handrail"]),
    ("FC_DL_PsdTrainDwellInterlockChk", "DL_Motion", ["站台门", "联锁", "psd"]),
    ("FC_DL_PointMachineCurrentProfileChk", "DL_Motion", ["道岔", "转辙机", "current-profile"]),
    ("FC_DL_RailBucklingTempChk", "DL_Motion", ["胀轨", "轨温", "buckling"]),
    ("FC_DL_JetBridgeDockHeightCalc", "DL_Motion", ["廊桥", "对接", "jet-bridge"]),
    ("FC_DL_PaperDryerSteamCalc", "DL_Process", ["造纸", "烘缸", "dryer"]),
    ("FC_DL_HeadboxSliceOpeningCalc", "DL_Process", ["流浆箱", "唇口", "headbox"]),
    ("FC_DL_PrintRegisterDevCalc", "DL_Process", ["印刷", "套印", "register"]),
    ("FC_DL_StenterOverfeedCalc", "DL_Process", ["定型机", "超喂", "stenter"]),
    ("FC_DL_RingSpindleEndBreakChk", "DL_Process", ["细纱", "断头", "ring-spindle"]),
    ("FC_DL_GlassTemperQuenchPressureCalc", "DL_Process", ["钢化", "风压", "temper"]),
    ("FC_DL_RollerKilnFiringCycleCalc", "DL_Process", ["辊道窑", "烧成周期", "roller-kiln"]),
    ("FC_DL_CastableWaterRatioChk", "DL_Process", ["耐火", "浇注料", "castable"]),
    ("FC_DL_GreenhouseDegreeDayCalc", "DL_Process", ["温室", "积温", "degree-day"]),
    ("FC_DL_DripIrrigationUniformityCalc", "DL_Process", ["滴灌", "均匀度", "uniformity"]),
    ("FC_DL_SiloVentilationDewPointChk", "DL_Process", ["粮仓", "露点", "ventilation"]),
    ("FC_DL_AmmoniaLiquidLevelChk", "DL_Process", ["氨制冷", "液位", "ammonia"]),
    ("FC_DL_AirCompressorSpecificPowerCalc", "DL_Process", ["空压", "比功率", "specific-power"]),
    ("FC_DL_BaghousePulseIntervalCalc", "DL_Process", ["布袋除尘", "脉冲清灰", "baghouse"]),
]

B_C2ST = [
    ("FB_DL_SCurve7Eval", "DL_Motion", ["运动规划", "s曲线", "c2st"], "github byeongkyu/s_velocity_profile_generator"),
    ("FB_DL_MotionProfile", "DL_Motion", ["运动规划", "梯形速度", "c2st"], "github WRidder/MotionProfileGenerator"),
    ("FB_DL_Mdh6PosJacobian", "DL_Motion", ["机器人", "雅可比", "mdh", "c2st"], "github Enter3080/Robotic-Arm-Kinematics-Library"),
]

D_AUTHOR = [
    ("FC_DL_PidBumplessTransferCalc", "DL_Algo", ["pid", "无扰切换", "抗饱和"]),
    ("FC_DL_SmithPredictorCalc", "DL_Algo", ["smith预估", "纯滞后", "补偿"]),
    ("FC_DL_AsymRateLimiterCalc", "DL_Algo", ["速率限制", "非对称", "ramp"]),
    ("FC_DL_ValveStictionIndexCalc", "DL_Algo", ["阀门粘滞", "stiction", "诊断"]),
    ("FC_DL_LoopOscillationIndexCalc", "DL_Algo", ["振荡检测", "过零率", "oscillation"]),
    ("FC_DL_CrossCorrDelayCalc", "DL_Algo", ["互相关", "滞后估计", "delay"]),
    ("FC_DL_SilPfdAvgCalc", "DL_Algo", ["功能安全", "sil", "pfd"]),
    ("FC_DL_ProofTestIntervalCalc", "DL_Algo", ["功能安全", "验证测试", "proof-test"]),
    ("FC_DL_AlarmFloodSuppressCalc", "DL_Algo", ["报警管理", "泛滥抑制", "eemua191"]),
    ("FC_DL_BatchPhaseTransitionChk", "DL_Algo", ["isa88", "批处理", "相转移"]),
    ("FC_DL_RecipeParamVerifyCalc", "DL_Algo", ["配方", "参数校验", "recipe"]),
    ("FC_DL_RingBufferIndexCalc", "DL_Algo", ["环形缓冲", "索引", "ring-buffer"]),
    ("FC_DL_MovingMedianFilterCalc", "DL_Algo", ["中值滤波", "尖峰", "median"]),
    ("FC_DL_AdaptiveEmaWeightCalc", "DL_Algo", ["指数平滑", "自适应", "ema"]),
    ("FC_DL_HaarDenoiseStepCalc", "DL_Algo", ["小波", "去噪", "haar"]),
    ("FC_DL_QuadratureDecodeCalc", "DL_Algo", ["编码器", "正交解码", "quadrature"]),
    ("FC_DL_BacklashCompCalc", "DL_Algo", ["反向间隙", "补偿", "backlash"]),
    ("FC_DL_SteamTrapFailDiagCalc", "DL_Algo", ["疏水阀", "故障诊断", "steam-trap"]),
    ("FC_DL_PumpNpshMarginChk", "DL_Process", ["泵", "汽蚀余量", "npsh"]),
    ("FC_DL_CompressorSurgeMarginCalc", "DL_Process", ["压缩机", "喘振裕度", "surge"]),
    ("FC_DL_EjectorStageVacuumCalc", "DL_Process", ["喷射器", "真空", "ejector"]),
    ("FC_DL_CrystallizerSupersatCalc", "DL_Process", ["结晶", "过饱和度", "supersaturation"]),
]


def main():
    reg = json.load(io.open(REG, encoding="utf-8"))
    comps = reg["components"]
    have = {re.sub(r"[^a-z0-9]", "", c["name"].lower()) for c in comps}
    now = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
    added, skipped = 0, []
    rows = []
    for n, cat, tags in C_SCEN:
        rows.append((n, cat, tags, {"mode": "scenario-synth",
                                    "source": "道莅原创 · 虚拟场景生成（场景规格自设，零代码复制）",
                                    "license": "MIT", "ref_tag": "R179-SCEN"}))
    for n, cat, tags, src in B_C2ST:
        rows.append((n, cat, tags, {"mode": "original-cport", "source": src,
                                    "license": "MIT", "ref_tag": "R179-C2ST"}))
    for n, cat, tags in D_AUTHOR:
        rows.append((n, cat, tags, {"mode": "original-author",
                                    "source": "道莅自研 clean-room（零代码复制，数值脚本回代）",
                                    "license": "MIT", "ref_tag": "R179-AUTHOR"}))
    for name, cat, tags, origin in rows:
        k = re.sub(r"[^a-z0-9]", "", name.lower())
        if k in have:
            skipped.append(name)
            continue
        path = os.path.join(LIB, cat, name + ".st")
        if not os.path.exists(path):
            skipped.append(name + "(missing)")
            continue
        lines = io.open(path, encoding="utf-8", errors="ignore").read().count("\n") + 1
        comps.append({
            "name": name, "category": cat, "type": name.split("_")[0],
            "file_path": path, "function_tags": tags,
            "complexity": "C3" if lines > 90 else ("C2" if lines > 60 else "C1"),
            "lines": lines, "l2_status": "l2-pass", "registered_at": now,
            "origin": origin, "round": "R179-MIXED",
            "description": "R179 %s 件：%s（%s）" % (origin["ref_tag"], name, "、".join(tags[:2])),
            "_key": k.upper(), "_t": "T2",
        })
        have.add(k)
        added += 1
    reg["components"] = comps
    reg["total_components"] = len(comps)
    reg["total"] = len(comps)
    reg["last_updated"] = now
    json.dump(reg, io.open(REG, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("登记 %d 件，跳过 %d：%s" % (added, len(skipped), skipped[:6]))
    print("registry 总数", len(comps))


if __name__ == "__main__":
    main()
