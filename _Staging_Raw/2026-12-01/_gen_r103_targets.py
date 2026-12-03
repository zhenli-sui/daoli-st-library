# -*- coding: utf-8 -*-
"""R103 规划表 + 目标清单生成器（WS-01-PLAN / S1 规划查重官）
生成 r103_targets.json 并做四查实测取证（名称唯一 / 令牌近似 / 族内自撞 / 复杂度分布）。
不写任何 .st 代码。
"""
import json, re, os, collections

BASE = os.path.dirname(os.path.abspath(__file__))
NAMES = os.path.join(BASE, '_names_r103.txt')

# ---------------------------------------------------------------- 44 件数据
# (no, name, category, kind, family, complexity, purpose, interface)
D = [
# ---- F1 连铸结晶器非正弦振动（8 简单 1-8 + 2 复杂 9-10）
(1, 'FC_DL_CasterOscWaveformCalc', 'DL_Motion', 'FC', 'CasterOsc', 'C2',
 '非正弦振动波形离散化：振幅/振频/偏斜率→上下行时间比、位移-速度-加速度曲线表',
 'IN(fAmpMm,fFreqCpm,fSkewRatio,fCastSpeedMpm,nSegCnt) OUT(afPosMm[1..32],afVelMms[1..32],fUpDownRatio,bValid)'),
(2, 'FC_DL_CasterNegStripRatioCalc', 'DL_Motion', 'FC', 'CasterOsc', 'C2',
 '负滑脱时间与负滑脱率由波形与拉速反算，附振痕深度经验估算',
 'IN(fAmpMm,fFreqCpm,fSkewRatio,fCastSpeedMpm) OUT(fNegStripS,fNegStripRatio,fOscMarkDepthMm,bValid)'),
(3, 'FC_DL_CasterOscLeadRateCalc', 'DL_Motion', 'FC', 'CasterOsc', 'C2',
 '振动领先率与同步误差计算，给出最佳振频匹配区间',
 'IN(fCastSpeedMpm,fFreqCpm,fLeadRatioSp) OUT(fLeadRateAct,fFreqBest,fSyncErrPct,bValid)'),
(4, 'FC_DL_CasterMoldSlagFeedCalc', 'DL_Motion', 'FC', 'CasterOsc', 'C2',
 '保护渣消耗速率与渣膜厚度：按断面周长、拉速与渣耗 kg/t 折算 L/min 与 mm',
 'IN(fSectionPerimM,fCastSpeedMpm,fPowderKgPerT,fSlagDensity) OUT(fPowderFeedLmin,fFilmThkMm,bValid)'),
(5, 'FB_DL_CasterOscTableAxisLimit', 'DL_Motion', 'FB', 'CasterOsc', 'C3',
 '结晶器振动台伺服轴运动封装：软限位、加速度与加加速度限幅、跟随误差分级',
 'IN(iAxis)I(fSpPosMm,fSpVelMms,fAccMax,fJerkMax,fFollowErrLim) OUT(fPosActMm,fVelActMms,bInPos,bFault,nErrCode)'),
(6, 'FB_DL_CasterOscSyncGuard', 'DL_Motion', 'FB', 'CasterOsc', 'C3',
 '振动-拉速同步偏差守护：偏差超限降速拉速给定，跨拍锁存待复位（R20）',
 'IN(bEnable,bReset,fCastSpeedSp,fCastSpeedAct,fOscFreqAct,fSyncLimPct,tHoldS) OUT(fCastSpeedOut,fSyncDevPct,bTripped,bFault,nErrCode)'),
(7, 'FB_DL_CasterSecondaryWaterCtrl', 'DL_Motion', 'FB', 'CasterOsc', 'C3',
 '二冷水比水量随拉速比例给定：四段冷却区独立比水量参数化，含水量低限联锁',
 'IN(bEnable,bReset,fCastSpeedMpm,afRatioLkg[1..4],anZoneEn[1..4]) OUT(afWaterLmin[1..4],fTotalM3h,bReady,bFault,nErrCode)'),
(8, 'FC_DL_CasterShellThicknessCalc', 'DL_Motion', 'FC', 'CasterOsc', 'C2',
 '凝固坯壳厚度平方根定律与冶金长度：mm/min 与 m 双量纲换算（R23）',
 'IN(fSolidConst,fDwellS,fCastSpeedMpm,fSuperheatC) OUT(fShellThkMm,fMetLengthM,fSolidFrac,bValid)'),
(9, 'FB_DL_CasterStartCastSeq', 'DL_Motion', 'FB', 'CasterOsc', 'C4',
 '开浇全序状态机：准备-引锭-起步-拉速爬坡-过渡坯-正常浇注-封顶，28 项错误码、断点续行',
 'IN(bEnable,bReset,bStart,bStop,afZoneTemps[1..8],fMoldLevel,fCastSpeedAct,tTimeout) OUT(eState,fCastSpeedSp,fMoldOscFreqCpm,bDone,bFault,nErrCode)'),
(10, 'FB_DL_CasterWidthRampSeq', 'DL_Motion', 'FB', 'CasterOsc', 'C4',
 '结晶器在线调宽过渡序状态机：窄面松开-步进调宽-夹紧-锥度复核，26 项错误码、同拍竞态防误动',
 'IN(bEnable,bReset,fWidthSpMm,fWidthActMm,afNarrowFacePos[1..4],fTaperSpPct,tRampS) OUT(eState,afNarrowFaceSp[1..4],fTaperActPct,bDone,bFault,nErrCode)'),

# ---- F2' SMT 表面贴装（族域换域后）（8 简单 11-18 + 2 复杂 19-20）
(11, 'FC_DL_SmtPlaceTactTimeCalc', 'DL_Motion', 'FC', 'SmtMount', 'C2',
 '贴装节拍与理论产能：XY 行程/加速度梯形曲线+取放时间→s/点 与 CPH（R23 量纲换算）',
 'IN(fStrokeMm,fAccMps2,fPickS,fPlaceS,nHeadCnt) OUT(fCycleSPerPt,fCph,bValid)'),
(12, 'FC_DL_SmtTapeIndexCalc', 'DL_Motion', 'FC', 'SmtMount', 'C2',
 '编带飞达步距推进与剩余料数：4/8/12mm 编带、空料孔计数、跨拍剩余量锁存（R20）',
 'IN(fTapePitchMm,nAdvanceStep,nPocketPerReel,nEmptySkip) OUT(fAdvanceMm,nRemainPocket,bNearEnd,bValid)'),
(13, 'FC_DL_SmtPickDepthCalc', 'DL_Motion', 'FC', 'SmtMount', 'C2',
 '吸嘴取料下压深度与 Z 轴补偿：元件厚度、编带盖膜厚度、基板翘曲叠加',
 'IN(fCompThkMm,fTapeCoverMm,fBoardWarpMm,fNozzleLenMm) OUT(fPickDepthMm,fZCompMm,bValid)'),
(14, 'FC_DL_SmtVisionOffsetCalc', 'DL_Motion', 'FC', 'SmtMount', 'C2',
 '视觉对中偏差→XYθ 贴装补偿量：像素到 mm 标定换算与旋转中心解耦（R23）',
 'IN(fPixPerMm,fDxPix,fDyPix,fThetaDeg,fRotCenterMm) OUT(fCompXMm,fCompYMm,fCompThetaDeg,bValid)'),
(15, 'FB_DL_SmtMountHeadAxisLimit', 'DL_Motion', 'FB', 'SmtMount', 'C3',
 '贴装头 Z 轴与 θ 轴限幅封装：软限位、碰撞探测、吸嘴偏摆抑制',
 'IN(iAxisZ,iAxisTheta,fSpZMm,fSpThetaDeg,fForceLimN) OUT(fZActMm,fThetaActDeg,bInPos,bFault,nErrCode)'),
(16, 'FB_DL_SmtFeederBankGuard', 'DL_Motion', 'FB', 'SmtMount', 'C3',
 '飞达组料尽/编带断裂/供料异常联锁：位号级报警与整机降速，跨拍锁存（R20/R21）',
 'IN(bEnable,bReset,abTapeEnd[1..16],abFeedErr[1..16],tDebounceS) OUT(nFaultSlot,afSlotRunHr[1..16],bDegrade,bFault,nErrCode)'),
(17, 'FB_DL_SmtPickBlowSeq', 'DL_Motion', 'FB', 'SmtMount', 'C3',
 '吸嘴真空吸取/吹卸时序与真空度闭环监视：四相推进、真空不足重取、吹卸残余吸附检测',
 'IN(bEnable,bReset,bPickCmd,fVacActKpa,fVacPickKpa,fVacRelKpa,tPickS,tBlowS) OUT(eState,fVacOutKpa,bPicked,bFault,nErrCode)'),
(18, 'FC_DL_SmtStencilSqueegeeCalc', 'DL_Motion', 'FC', 'SmtMount', 'C2',
 '锡膏印刷刮刀速度/压力与面积比：开口面积比、刮刀角度→锡膏转移量（R23）',
 'IN(fApertureAreaMm2,fApertureWallMm,fSqueegeeDeg,fSpeedMmS,nPrintStroke) OUT(fPressN,fPasteVolMm3,fAreaRatio,bValid)'),
(19, 'FB_DL_SmtNozzleSwapSeq', 'DL_Motion', 'FB', 'SmtMount', 'C4',
 '吸嘴自动更换序状态机：回库-吹卸-对位-插拔-校验-复位，25 项错误码、多库位轮换与同拍竞态防护',
 'IN(bEnable,bReset,nNozzleSp,nNozzleAct,abStationOcc[1..8],fPosTolMm,tChangeS) OUT(eState,fCarrierPosMm,bNozzleOk,bDone,bFault,nErrCode)'),
(20, 'FB_DL_SmtBoardMountSeq', 'DL_Motion', 'FB', 'SmtMount', 'C4',
 '整板贴装批次序状态机：进板-夹紧-基准标记识别-逐点贴装-复检-出板，30 项错误码、断点续贴',
 'IN(bEnable,bReset,bBoardInPcb,nPtTotal,afPtVision[1..8],fBoardWarpMm,tPerBoard) OUT(eState,nPtDone,fBoardCycleS,bDone,bFault,nErrCode)'),

# ---- F3 沥青混合料配合比与马歇尔指标（8 简单 21-28 + 2 复杂 29-30）
(21, 'FC_DL_AsphaltGradationPassCalc', 'DL_Algo', 'FC', 'AsphaltMix', 'C2',
 '级配通过率与级配曲线：12 级筛孔累计通过率、级配指数与规范包络越界判定',
 'IN(afSieveMm[1..12],afRetainPct[1..12],nSieveCnt) OUT(afPassPct[1..12],fGradationMod,bInEnvelope)'),
(22, 'FC_DL_AsphaltMarshallModulusCalc', 'DL_Algo', 'FC', 'AsphaltMix', 'C2',
 '马歇尔稳定度与流值→马歇尔模数 kN/mm，附温度与加载速率修正',
 'IN(fStabilityKn,fFlowMm,fSpecTempC,fLoadRateMmMin) OUT(fMarshallMod,fTempCorrFactor,bValid)'),
(23, 'FC_DL_AsphaltVoidParamCalc', 'DL_Algo', 'FC', 'AsphaltMix', 'C2',
 '空隙率 VV/VMA/VFA：毛体积相对密度、理论最大相对密度与沥青用量三算',
 'IN(fBulkSg,fTheoMaxSg,fBinderPct,fAggBulkSg) OUT(fVv,fVma,fVfa,bValid)'),
(24, 'FC_DL_AsphaltBinderFilmCalc', 'DL_Algo', 'FC', 'AsphaltMix', 'C2',
 '沥青膜厚 μm：集料比表面积与有效沥青含量的量纲换算（R23，含算例 11.1 μm）',
 'IN(fSurfaceAreaM2kg,fBinderEffPct,fBinderSg) OUT(fFilmThkUm,fBinderVolM3,bValid)'),
(25, 'FB_DL_AsphaltDrumTempCtrl', 'DL_Algo', 'FB', 'AsphaltMix', 'C3',
 '骨料烘干滚筒出口温度闭环：燃烧器给定+料帘前馈，含超温切断与低温湿料联锁',
 'IN(bEnable,bReset,fTempSpC,fTempActC,fMoisturePct,fBurnerMaxPct) OUT(fBurnerOutPct,fTempErrC,bReady,bFault,nErrCode)'),
(26, 'FB_DL_AsphaltBinderTankCtrl', 'DL_Algo', 'FB', 'AsphaltMix', 'C3',
 '沥青罐双区加热保温控制：导热油阀分程、高温老化保护、罐位联锁',
 'IN(bEnable,bReset,afTempSpC[1..2],afTempActC[1..2],fLevelPct) OUT(afValveOutPct[1..2],fTempAvgC,bReady,bFault,nErrCode)'),
(27, 'FB_DL_AsphaltHotBinGuard', 'DL_Algo', 'FB', 'AsphaltMix', 'C3',
 '热料仓料位/溢料/串仓联锁：五仓料位分级、满仓禁卸、串仓锁存（R20）',
 'IN(bEnable,bReset,afBinLevelPct[1..5],anBinSel[1..5],tDebounceS) OUT(afBinLevelOut[1..5],abBinAlarm[1..5],nBinBlocked,bOverflow,bFault,nErrCode)'),
(28, 'FC_DL_AsphaltMixTempWindowCalc', 'DL_Algo', 'FC', 'AsphaltMix', 'C2',
 '拌和与压实温度窗口：沥青黏温曲线（Saal 式）反算等黏温度区间与施工裕度（R23）',
 'IN(fPen25,fSoftPointC,fViscMixPas,fViscCompPas) OUT(fMixTempLoC,fMixTempHiC,fCompTempLoC,fCompTempHiC,bValid)'),
(29, 'FB_DL_AsphaltMixDesignSeq', 'DL_Algo', 'FB', 'AsphaltMix', 'C4',
 '配合比设计试验序状态机：试拌-成型-击实-养生-稳定度/流值-体积指标-报告，27 项错误码',
 'IN(bEnable,bReset,nSpecimenCnt,afMarshall[1..4],afVoidReq[1..3],fOacSpPct,tCureS) OUT(eState,nSpecDone,fOacActPct,bAccept,bFault,nErrCode)'),
(30, 'FB_DL_AsphaltRapTransitionSeq', 'DL_Algo', 'FB', 'AsphaltMix', 'C4',
 'RAP 再生料掺配过渡序状态机：新料/RAP 比例切换、温度补偿、阶梯过渡，26 项错误码',
 'IN(bEnable,bReset,fRapRatioSp,fRapRatioAct,fRapMoisture,fDrumTempAct,tRampS) OUT(eState,fRapRatioOut,fTempCompC,bDone,bFault,nErrCode)'),

# ---- F4 空分装置深冷精馏与膨胀机（8 简单 31-38 + 2 复杂 39-40）
(31, 'FC_DL_AsuProductYieldCalc', 'DL_Process', 'FC', 'AsuPlant', 'C2',
 '进塔空气量与氧氮氩产品物料平衡：Nm³/h 标态换算与氧提取率（R23，含算例 91.1%）',
 'IN(fAirNm3h,fAirO2Pct,fProdO2Nm3h,fProdO2Pct,fWasteO2Pct) OUT(fO2ResourceNm3h,fO2RecoveryPct,fArPotentialNm3h,bValid)'),
(32, 'FC_DL_AsuTraceImpurityCalc', 'DL_Process', 'FC', 'AsuPlant', 'C2',
 '分子筛出口露点与 CO2/碳氢残留裕度：ppm/ppb 与 ℃ 露点双向折算',
 'IN(fDewPointC,fDewPointSpC,fCo2Ppm,fCo2SpPpm,fHcPpm) OUT(fDewMarginC,fCo2MarginPct,fHcIndex,bValid)'),
(33, 'FC_DL_AsuExpanderIsentropicCalc', 'DL_Process', 'FC', 'AsuPlant', 'C2',
 '透平膨胀机等熵效率与制冷量：进出口压力温度→焓降与单位制冷量 kJ/kg（R23）',
 'IN(fPInBara,fTInK,fPOutBara,fTOutK,fFlowNm3h) OUT(fIsenEff,fRefrigKjKg,fRefrigKw,bValid)'),
(34, 'FC_DL_AsuO2PurityCalc', 'DL_Process', 'FC', 'AsuPlant', 'C2',
 '产品氧纯度与粗氩馏分氧含量关系：上塔回流比与氩提取率联算',
 'IN(fPurityO2Pct,fCrudeArO2Pct,fArRecoveryPct,fWasteN2O2Ppm) OUT(fO2ImpurityPpm,fArYieldPct,fPurityMargin,bValid)'),
(35, 'FB_DL_AsuExpanderSpeedGuard', 'DL_Process', 'FB', 'AsuPlant', 'C3',
 '膨胀机超速/喘振/带液保护：三路判据分级、超速即切、跨拍锁存待复位（R20）',
 'IN(bEnable,bReset,fSpeedRpm,fSpeedMaxRpm,fVibUm,fTInK,fTMinK) OUT(fSpeedTripRpm,bTripped,bFault,nErrCode)'),
(36, 'FB_DL_AsuLowerTowerLevelCtrl', 'DL_Process', 'FB', 'AsuPlant', 'C3',
 '下塔液空液位闭环：节流阀分程+液位高低限联锁，防液泛与抽空',
 'IN(bEnable,bReset,fLevelSpPct,fLevelActPct,fPressDiffKpa) OUT(fValveOutPct,fLevelErrPct,bReady,bFault,nErrCode)'),
(37, 'FB_DL_AsuPerliteGuard', 'DL_Process', 'FB', 'AsuPlant', 'C3',
 '冷箱跑冷与保温监测：珠光砂温度梯度、结霜点定位与分级报警（R20 锁存）',
 'IN(bEnable,bReset,afSkinTempC[1..8],fAmbientC,fColdLossMaxPct) OUT(fColdLossPct,nHotSpotIdx,bAlarm,bFault,nErrCode)'),
(38, 'FC_DL_AsuCooldownRateCalc', 'DL_Process', 'FC', 'AsuPlant', 'C2',
 '冷箱冷却降温速率与积液时间估算：℃/h 与 h 换算（R23，含算例 4.5 K/h→49 h）',
 'IN(fMassT,fTempStartC,fTempTargetC,fRefrigKw,fLossKw) OUT(fRateKh,fCooldownH,fTotalRefrigKj,bValid)'),
(39, 'FB_DL_AsuMolecularSieveSwitchSeq', 'DL_Process', 'FB', 'AsuPlant', 'C4',
 '分子筛纯化器切换再生序状态机：吸附-卸压-加热-冷吹-充压-并列，25 项错误码、双塔同拍互斥',
 'IN(bEnable,bReset,nAdsorberSel,afBedTempC[1..2],fDewPointC,fPressBara,tStepS) OUT(eState,afValveCmd[1..8],bSwitchDone,bFault,nErrCode)'),
(40, 'FB_DL_AsuColdBoxCooldownSeq', 'DL_Process', 'FB', 'AsuPlant', 'C4',
 '冷箱冷却积液开车序状态机：吹扫-降温-下塔积液-上塔积液-调纯-出氧，31 项错误码、断点续行',
 'IN(bEnable,bReset,fTempTargetC,afTempC[1..6],fLevelPct,fPurityO2Pct,tStepS) OUT(eState,fExpanderLoadPct,fCooldownProgPct,bDone,bFault,nErrCode)'),

# ---- F5 真空制盐蒸发结晶与盐浆密度（4 简单 41-44）
(41, 'FC_DL_SaltCrystMagmaDensityCalc', 'DL_Base', 'FC', 'SaltCryst', 'C2',
 '盐浆（晶浆）密度与固含量互算：含 NaCl 溶解度温度修正与母液夹带（R23，含算例 1290 kg/m³↔9.4 %vol）',
 'IN(fDensityKgM3,fTempC,fLiquorDensityKgM3,fCrystalDensityKgM3) OUT(fSolidVolPct,fSolidGL,fSaturationPct,bValid)'),
(42, 'FC_DL_SaltCrystUniformityCalc', 'DL_Base', 'FC', 'SaltCryst', 'C2',
 '晶粒分级粒径分布：筛分级数组→D10/D50/D90、变异系数 CV 与均匀度指数',
 'IN(afSieveMm[1..8],afRetainPct[1..8],nSieveCnt) OUT(fD10Mm,fD50Mm,fD90Mm,fCvPct,bValid)'),
(43, 'FC_DL_SaltCrystMetastableWidthCalc', 'DL_Base', 'FC', 'SaltCryst', 'C2',
 '介稳区宽度与过饱和度裕度：饱和浓度温变曲线→可用过饱和窗口与晶核爆发判据（R23）',
 'IN(fTempC,fConcPct,fCoolRateKh,fSeedLoadPct) OUT(fSuperSatRatio,fMetastableWidthK,fNucleationIndex,bValid)'),
(44, 'FB_DL_SaltCrystMotherLiquorGuard', 'DL_Base', 'FB', 'SaltCryst', 'C3',
 '母液排放与杂质富集联锁：硫酸根/钙镁富集度累计、定时定量排放、跨拍锁存（R20/R21）',
 'IN(bEnable,bReset,fSo4G50L,fCaMgG50L,fDensityKgM3,fPurgeIntervalMin) OUT(fPurgeValvePct,fEnrichRatio,bPurgeReq,bFault,nErrCode)'),
]

assert len(D) == 44, len(D)

CAT_FAMILY = {
    'CasterOsc': 'F1 连铸结晶器非正弦振动与二冷水量控制',
    'SmtMount':  'F2 SMT 表面贴装（原 F2 轮胎硫化整族换域）',
    'AsphaltMix': 'F3 沥青混合料配合比与马歇尔指标',
    'AsuPlant':  'F4 空分装置深冷精馏与膨胀机（ASU）',
    'SaltCryst': 'F5 真空制盐蒸发结晶与盐浆密度',
}
FAMILY_CAT = {'CasterOsc': 'DL_Motion', 'SmtMount': 'DL_Motion', 'AsphaltMix': 'DL_Algo',
              'AsuPlant': 'DL_Process', 'SaltCryst': 'DL_Base'}

out = []
for no, name, cat, kind, fam, cpx, purpose, iface in D:
    assert cat == FAMILY_CAT[fam], (name, cat)
    assert name.split('_')[0] == kind + '_DL'[:0] or name.startswith(kind + '_DL_'), name
    out.append({
        'no': no, 'name': name, 'category': cat, 'kind': kind, 'family': fam,
        'complexity': cpx, 'purpose': purpose, 'interface': iface,
        'batch': fam, 'tier': 'complex' if cpx == 'C4' else 'simple',
        'prefix': kind + '_DL_',
        'source_tag': '自研原创/行业族-' + CAT_FAMILY[fam].split(' ', 1)[1],
    })

with open(os.path.join(BASE, 'r103_targets.json'), 'w', encoding='utf-8') as f:
    json.dump(out, f, ensure_ascii=False, indent=1)

# ---------------------------------------------------------------- 四查取证
names = [l.strip() for l in open(NAMES, encoding='utf-8') if l.strip()]
nlow = [n.lower() for n in names]
lowset = set(nlow)
pl = [x['name'] for x in out]
pllow = [n.lower() for n in pl]

print('库内在册名称条数 =', len(names))
print('本表件数 =', len(out))
print('名称全字匹配命中(区分大小写) =', len(set(pl) & set(names)))
print('名称小写匹配命中(不区分大小写) =', len(set(pllow) & lowset))
print('本表内部去重后条数 =', len(set(pl)), '(应=44)')

# 令牌级近似：CamelCase 分词后与全库共 3 段以上相同者
def toks(n):
    body = n
    for p in ('FB_DL_', 'FC_DL_', 'I_DL_', 'ST_DL_', 'E_DL_'):
        if body.startswith(p):
            body = body[len(p):]
            break
    return set(t.lower() for t in re.findall(r'[A-Z][a-z0-9]*|[A-Z]+(?![a-z])', body))

# 通用命名词（不构成「同宾语」证据），滤掉后只比「工艺宾语段」
GENERIC = set('''calc ctrl seq guard limit axis time rate temp level param ratio offset value out chk
est idx pct num max min def std unit conv mon watch base ex pt cnt sel sum avg ram raw
start stop run mode sp act set res ok err code bank ctl calc2 step'''.split())

lib_tok = [(n, toks(n)) for n in names]
susp = []
for n in pl:
    t = toks(n)
    best = []
    for ln, lt in lib_tok:
        inter = (t & lt) - GENERIC
        if len(inter) >= 1 and len(inter) / max(1, len((t | lt) - GENERIC)) > 0.34:
            best.append((len(inter), ln, sorted(inter)))
    best.sort(reverse=True)
    if best:
        susp.append((n, best[:3]))
print('令牌级近似(非通用宾语段≥1 且 Jaccard>0.34) 疑似条数 =', len(susp))
for n, b in susp:
    print('  ', n, '->', '; '.join('%s(共%d:%s)' % (x[1], x[0], ','.join(x[2])) for x in b))

# 同族同根：族根 token 是否已在库内出现（族级饱和）
roots = {'CasterOsc': ['caster', 'continuouscast', 'moldosc'],
         'SmtMount': ['smt', 'smd', 'stencil', 'pickplace', 'placement'],
         'AsphaltMix': ['asphalt', 'marshall', 'gradation', 'bitumen'],
         'AsuPlant': ['asu', 'cryogen', 'expander', 'coldbox', 'airsep'],
         'SaltCryst': ['vacuumsalt', 'saltcryst', 'magma', 'motherliquor']}
print('\n--- 族根实测（全库小写子串） ---')
for fam, rs in roots.items():
    row = []
    for r in rs:
        c = sum(1 for n in nlow if r in n)
        row.append('%s=%d' % (r, c))
    print('%-11s %s' % (fam, ' / '.join(row)))

# 形态分布
c = collections.Counter(x['complexity'] for x in out)
kc = collections.Counter(x['kind'] for x in out)
print('\n复杂度分布:', dict(sorted(c.items())))
print('kind 分布:', dict(kc))
for fam in FAMILY_CAT:
    sub = [x for x in out if x['family'] == fam]
    print('  %-11s 件数=%2d  C4=%d  简单=%d  连号=%d-%d  分类=%s' % (
        fam, len(sub), sum(1 for x in sub if x['complexity'] == 'C4'),
        sum(1 for x in sub if x['complexity'] != 'C4'),
        sub[0]['no'], sub[-1]['no'], sub[0]['category']))
print('分类分布:', dict(collections.Counter(x['category'] for x in out)))
print('\n已写出 r103_targets.json')
