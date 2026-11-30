# -*- coding: utf-8 -*-
import json
FAM = {
 "A": "RO/NF 膜法水处理",
 "B": "压缩空气系统能效",
 "C": "锂电极片涂布辊压",
 "D": "浮法玻璃锡槽退火",
}
T = [
("FC_DL_RoRecoveryCalc","DL_Process",2,"simple","A","由进水量与产水量算系统回收率并给出浓水流量，含分母零闸与 0~100% 物理域校验","IN: fFeedFlowM3h,fPermeateFlowM3h,fRecoveryMaxPct / OUT: fRecoveryPct,fBrineFlowM3h,xValid"),
("FC_DL_RoFluxCalc","DL_Process",2,"simple","A","由产水体积流量与有效膜面积算膜通量 LMH，并给温度校正通量，含面积与温度零闸","IN: fPermeateFlowM3h,fMembraneAreaM2,fTempC / OUT: fFluxLMH,fFluxTempCorrLMH,xValid"),
("FC_DL_RoOsmoticPressureCalc","DL_Process",2,"simple","A","由给水 TDS 与温度算渗透压（van't Hoff 简化式含温度系数），TDS 上限钳制","IN: fTdsMgL,fTempC / OUT: fOsmoticBar,xValid"),
("FC_DL_RoNetDrivingPressureCalc","DL_Process",3,"simple","A","净驱动压 NDP = 平均给水压 − 渗透压 − 浓水压降，负值判失效","IN: fFeedBar,fConcentrateBar,fOsmoticBar,fChannelDropBar / OUT: fNdpBar,xValid"),
("FC_DL_RoConcentrationPolarizationCalc","DL_Process",3,"simple","A","浓差极化因子由膜面横流速度与通量估算，含流速零闸与因子上限","IN: fFluxLMH,fCrossFlowMps,fMassTransCoef / OUT: fCpFactor,xValid"),
("FC_DL_RoScaleSaturationIndexCalc","DL_Process",3,"simple","A","朗格利尔饱和指数 LSI 由 pH/温度/钙硬度/碱度/TDS 计算并判结垢风险等级","IN: fPh,fTempC,fCaHardnessMgL,fAlkalinityMgL,fTdsMgL / OUT: fLsi,iRiskLvl,xValid"),
("FC_DL_RoBrineFlowTargetCalc","DL_Process",2,"simple","A","按目标回收率反算浓水排放流量目标并对最小浓水流量做下限保护","IN: fFeedFlowM3h,fTargetRecoveryPct,fMinBrineFlowM3h / OUT: fBrineTargetM3h,xValid"),
("FC_DL_RoStagePressureDropCalc","DL_Process",2,"simple","A","段间压降由段流量与阻力系数算，并判压降超限报警","IN: fStageFlowM3h,fResistCoef,fDropLimitBar / OUT: fDropBar,xAlarm,xValid"),
("FB_DL_RoPermeateQualityWatch","DL_Process",2,"simple","A","产水电导率超限监视：去抖延时 + 回差 + 连续超限计数，输出报警与趋势方向","IN: xEn,fCondUsCm,fLimitUsCm,fHystUsCm,tDebounceS / OUT: xAlarm,xRising,xValid; ENUM E_DL_RpqwState"),
("FB_DL_RoMembraneFlushSeq","DL_Process",4,"complex","A","RO 停机冲洗状态机：待机→低压冲洗→浸泡→排放→完成，含故障兜底与总超时（CASE + ELSE）","IN: xStart,xFault,xLowLevel,fFlushFlowM3h,tFlushS,tSoakS / OUT: xFlushValve,xBrineValve,xDone,xBusy,eState; ENUM E_DL_RoFlushState"),
("FC_DL_AirCompSpecificPowerCalc","DL_Process",2,"simple","B","比功率 = 轴功率/排气量，含排气量零闸与能效等级判定","IN: fShaftKW,fFadM3min / OUT: fSpecificKW,fSecPerM3,xValid"),
("FC_DL_AirCompFreeAirDeliveryCalc","DL_Process",2,"simple","B","储气罐压降法算自由排气量 FAD 并折算标准状态","IN: fTankM3,fDropBar,fTimeS,fAtmBar,fTempC / OUT: fFadM3min,fFadNormM3min,xValid"),
("FC_DL_AirDewPointCalc","DL_Process",3,"simple","B","由压力露点与工作压力换算常压露点，并含水量 g/m3","IN: fPdpC,fWorkBar / OUT: fAdpC,fMoistGm3,xValid"),
("FC_DL_AirLeakRateCalc","DL_Process",2,"simple","B","停机压降法算泄漏流量与泄漏占比，含时间零闸","IN: fTankM3,fP1Bar,fP2Bar,fTimeS,fAvgDemandM3min / OUT: fLeakM3min,fLeakPct,xValid"),
("FC_DL_AirReceiverSizingCalc","DL_Process",2,"simple","B","按允许压降与切换间隔算储气罐最小容积","IN: fDemandM3min,fAllowDropBar,fIntervalS,fAtmBar / OUT: fTankMinM3,xValid"),
("FC_DL_AirPipePressureDropCalc","DL_Process",2,"simple","B","按 Darcy-Weisbach 简化式算管段压降并判是否超允许值","IN: fFlowM3min,fPipeIDmm,fLengthM,fDensityKgM3 / OUT: fDropBar,xOverLimit,xValid"),
("FC_DL_AirNozzleConsumptionCalc","DL_Process",2,"simple","B","由喷嘴口径与供气压力算单喷嘴耗气量及总耗气","IN: fOrificeMm,fSupplyBar,iCount,fUsePct / OUT: fPerNozzleM3min,fTotalM3min,xValid"),
("FC_DL_AirCompLoadUnloadHystCalc","DL_Process",2,"simple","B","加载/卸载压力带由回差与最小循环时间算，防频繁启停","IN: fTargetBar,fHystBar,fMinCycleS,fRecvM3 / OUT: fLoadBar,fUnloadBar,xViable"),
("FC_DL_AirDryerPurgeLossCalc","DL_Process",2,"simple","B","吸附式干燥机再生耗气率与年运行成本估算","IN: fRatedFlowM3min,fPurgePct,fHoursYear,fPricePerKWh,fRatedKW / OUT: fLossM3min,fCostYear,xValid"),
("FB_DL_AirCompressorMasterSeq","DL_Process",4,"complex","B","空压机群控：主备轮换 + 加卸载 + 故障切换 + 运行小时均衡（CASE + ELSE 兜底）","IN: xAuto,xFault1,xFault2,fPressureBar,fTargetBar,fHystBar,tRotateH / OUT: xRun1,xRun2,xLoad1,xLoad2,eState; ENUM E_DL_AcmState"),
("FC_DL_CoaterWetThicknessCalc","DL_Process",2,"simple","C","由目标面密度与浆料固含量算湿膜厚度，含固含零闸","IN: fArealMgCm2,fSolidPct,fDensityGcm3 / OUT: fWetUm,xValid"),
("FC_DL_CoaterArealLoadingCalc","DL_Process",2,"simple","C","由干膜厚度与涂层密度算面密度 mg/cm2 并判偏差","IN: fDryThickUm,fDensityGcm3,fTargetMgCm2,fTolPct / OUT: fArealMgCm2,fDevPct,xPass,xValid"),
("FC_DL_CalenderGapCalc","DL_Process",2,"simple","C","由来料厚度与目标压实密度反算辊压间隙","IN: fInThickUm,fInDensityGcm3,fTargetDensityGcm3 / OUT: fGapUm,xValid"),
("FC_DL_CalenderLineLoadCalc","DL_Process",2,"simple","C","由辊压力与辊宽算线载荷 N/mm 及总压力","IN: fRollForceKN,fRollWidthMm / OUT: fLineLoadNmm,fTotalN,xValid"),
("FC_DL_ElectrodePorosityCalc","DL_Process",2,"simple","C","由压实密度与真密度算极片孔隙率，含真密度零闸与 0~100% 域校验","IN: fCompactionGcm3,fTrueDensityGcm3 / OUT: fPorosityPct,xValid"),
("FC_DL_ElectrodeCompactionRatioCalc","DL_Process",2,"simple","C","压实比 = 压实密度/来料密度，并判工艺窗口","IN: fCompactionGcm3,fGreenGcm3,fRatioMin,fRatioMax / OUT: fRatio,xInWindow,xValid"),
("FC_DL_CoaterDryZoneHeatCalc","DL_Process",3,"simple","C","烘箱分段热量由溶剂蒸发潜热与风量算，含效率归一化","IN: fSolventKgH,fLatentKJkg,fEfficiencyPct,fAirFlowM3h / OUT: fHeatKW,fAirHeatKW,xValid"),
("FC_DL_CoaterSolventBalanceCalc","DL_Process",3,"simple","C","溶剂衡算：入料带入 − 烘干排出 = 残留，判残留超限","IN: fCoatingKgH,fSolventPct,fExhaustKgH,fResidualLimitPct / OUT: fResidualKgH,fResidualPct,xOver,xValid"),
("FC_DL_CoaterTensionZoneCalc","DL_Process",2,"simple","C","涂布机分区张力由幅宽与单位张力算并算辊面线压","IN: fWebWidthMm,fUnitTensionNmm,fRollDiaMm / OUT: fTensionN,fLinePressNmm,xValid"),
("FB_DL_CoaterGapTrimSeq","DL_Process",4,"complex","C","涂布间隙-面密度串级微调状态机：测厚→算偏差→点动间隙→稳定判定→换卷，含故障与超时兜底","IN: xStart,xFault,fArealMeas,fArealTarget,fGapUm,tSettleS / OUT: fGapCmdUm,xTrim,xDone,eState; ENUM E_DL_CgtState"),
("FC_DL_FloatBathTempProfileCalc","DL_Process",3,"simple","D","锡槽分段温度线性插值与梯度计算，含段号越界钳制","IN: fT1C,fT2C,fT3C,fZoneLenM,iZone,fZoneSpanM / OUT: fLocalC,fGradCpm,xValid"),
("FC_DL_GlassRibbonWidthCalc","DL_Process",2,"simple","D","由拉边机线速与玻璃带拉引速度算带宽并判宽窄限","IN: fEdgeRollMps,fDrawMps,fWidthTargetMm,fTolPct / OUT: fWidthMm,fDevPct,xValid"),
("FC_DL_GlassThicknessCalc","DL_Process",2,"simple","D","由拉引体积流量与带速算玻璃带厚度（体积守恒式）","IN: fPullM3h,fRibbonWidthMm,fDrawMps / OUT: fThickMm,xValid"),
("FC_DL_LehrAnnealingScheduleCalc","DL_Process",3,"simple","D","退火窑温降速率由带速与区间温差算，并判是否在允许退火曲线内","IN: fZoneInC,fZoneOutC,fZoneLenM,fLineSpeedMmin / OUT: fCoolRateCmin,xInSchedule,xValid"),
("FC_DL_GlassResidualStressCalc","DL_Process",2,"simple","D","由温降速率与膨胀系数估算残余应力并判安全阈值","IN: fCoolRateCmin,fCtePerC,fThickMm,fYoungGpa / OUT: fStressMpa,xSafe,xValid"),
("FC_DL_TinBathAtmosphereCalc","DL_Process",2,"simple","D","锡槽保护气 N2/H2 配比由氧势目标与漏入量估算","IN: fO2TargetPpm,fLeakM3h,fTotalFlowM3h / OUT: fH2Pct,fFlowM3h,xValid"),
("FC_DL_FloatBathDrossCalc","DL_Process",2,"simple","D","锡渣生成速率由锡液温度与氧势估算并算清渣周期","IN: fTinTempC,fO2Ppm,fBathAreaM2 / OUT: fDrossKgH,fCleanPeriodH,xValid"),
("FC_DL_GlassCutOptimizeCalc","DL_Process",2,"simple","D","按两种订单长度组合算最优切裁方案与余料率（贪心，禁用动态数组）","IN: fRibbonLenM,fOrderLenA,fOrderLenB,iQtyA,iQtyB / OUT: fUtilPct,fScrapM,xValid"),
("FB_DL_LehrZoneTempSeq","DL_Process",2,"simple","D","退火窑分区升温/降温时序：斜坡 + 保温 + 超温保护","IN: xStart,fSetC,fRateCmin,fHoldS,fOverLimitC / OUT: fOutC,xDone,xBusy; ENUM E_DL_LztState"),
("FB_DL_FloatBathTopRollSeq","DL_Process",5,"complex","D","拉边机多轴同步序：就位→夹持→同步张角→跟踪带宽→退出，含多轴失步与故障兜底","IN: xStart,xFault,xInPos1,xInPos2,xInPos3,fAngleTargetDeg,fWidthMeasMm,tSyncS / OUT: xCmd1,xCmd2,xCmd3,fAngleDeg,xDone,eState; ENUM E_DL_FbtState"),
]
PLAN = []
for i, (n, cat, cm, tier, fam, func, io) in enumerate(T, 1):
    prefix = 'FB' if n.startswith('FB_') else ('FC' if n.startswith('FC_') else 'F')
    PLAN.append(dict(idx=i, name=n, category=cat, prefix=prefix, complexity=cm, tier=tier,
                     family=fam, family_name=FAM[fam], func=func, io=io, batch=(i - 1) // 10 + 1))
assert len(PLAN) == 40, len(PLAN)
assert sum(1 for p in PLAN if p['tier'] == 'complex') == 4, sum(1 for p in PLAN if p['tier'] == 'complex')
json.dump(PLAN, open('_Staging_Raw/2026-11-25/r90_targets.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

L = []
L.append("# ROUND_PLAN_R90 ｜ 2026-11-25 第 3 轮（冲刺轮）")
L.append("")
L.append("- 轮次：R90 ｜ 开始 07:45:30 ｜ 目标 40（复杂 4 + 简单 36）")
L.append("- 冲刺判定：今日累计 78 < 3x38=114 → **复杂件上限 4**，其余全部简单件")
L.append("- 修复名额：**0**（非当日首轮，铁律一）；本轮新件回修不计配额")
L.append("- 磁盘差集：registry 1,842 ≡ 磁盘 .st 1,842，双向差集 0，无重复写盘风险")
L.append("- 族模板：四族各 10 件（9 简单 + 1 复杂），编码席按族一次调用批量写盘")
L.append("")
L.append("| 序号 | 组件名 | 分类 | 前缀 | 功能 | 来源标签 | 复杂度 | 批次 | 档 |")
L.append("|---|---|---|---|---|---|---|---|---|")
for p in PLAN:
    L.append("| %d | `%s` | %s | %s | %s | clean-room/%s | C%d | %d | %s |" % (
        p['idx'], p['name'], p['category'], p['prefix'], p['func'].replace('|', '/'),
        p['family_name'], p['complexity'], p['batch'], '复杂' if p['tier'] == 'complex' else '简单'))
L.append("")
L.append("## 族分布")
for k in ["A", "B", "C", "D"]:
    ms = [p for p in PLAN if p['family'] == k]
    L.append("- **族 %s %s**（%d 件：简单 %d / 复杂 %d）：%s" % (
        k, FAM[k], len(ms), sum(1 for p in ms if p['tier'] == 'simple'),
        sum(1 for p in ms if p['tier'] == 'complex'), "、".join("`%s`" % p['name'] for p in ms)))
L.append("")
L.append("## 撞名与语义三查")
L.append("- 词根饱和度实测（grep 全库）：`ReverseOsmosis` 0 ／ `Nanofiltration` 0 ／ `Brine` 0 ／ `CompressedAir` 0 ／ `Coater` 0 ／ `FloatGlass` 0 ／ `TinBath` 0 ／ `ElectrodeCoating` 0 → 四族均为真空域")
L.append("- 近邻件避让：`Headbox`(2)/`PaperBasisWeight`/`PaperFormationIndex`/`DryerSteamDemand` 在册 → **弃用纸机族**（原首选，因近邻密集改浮法玻璃）；`CalenderRollPress` 在册 → 本轮仅做 `CalenderGap`/`CalenderLineLoad`，语义为间隙与线载荷而非辊压机本体")
L.append("- ENUM 命名隔离：四复杂件各用独立前缀 `E_DL_RoFlushState`/`E_DL_AcmState`/`E_DL_CgtState`/`E_DL_FbtState`，简单件 `E_DL_RpqwState`/`E_DL_LztState`，均与在册 1,842 名称集零交集（规避 R87 跨文件 ENUM 同名事故）")
L.append("- 驳回留痕：`FC_DL_PaperPressMoistureCalc`（近邻 `FC_DL_PaperBasisWeightCalc` 已覆盖水分修正）、`FC_DL_RoMembraneAreaSizing`（与 `RoFluxCalc` 面积口径重叠）—— 2 条规划期驳回")
open('_Staging_Raw/2026-11-25/ROUND_PLAN_R90.md', 'w', encoding='utf-8').write("\n".join(L) + "\n")

reg = json.load(open('INDEX_REGISTRY.json', encoding='utf-8'))['components']
names = {c['name'] for c in reg}
hit = [p['name'] for p in PLAN if p['name'] in names]
print("PLAN OK", len(PLAN), "complex", sum(1 for p in PLAN if p['tier'] == 'complex'))
print("NAME_COLLISION", hit)
