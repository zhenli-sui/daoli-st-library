# -*- coding: utf-8 -*-
import json, glob, os, re, collections

ROOT = r'C:\Library'
os.chdir(ROOT)
reg = json.load(open('INDEX_REGISTRY.json', encoding='utf-8'))
C = {c['name']: c for c in reg['components']}
DIRS = ['DL_Base', 'DL_MathData', 'DL_Algo', 'DL_Device', 'DL_Motion', 'DL_Process']
disk = {os.path.basename(f)[:-3]: d for d in DIRS for f in glob.glob(d + '/*.st')}

N = []
def a(name, kind, cat, fam, cplx, spec):
    N.append(dict(name=name, kind=kind, cat=cat, family=fam, complex=cplx, spec=spec))

# ---------- F1 硫酸/硝酸 ----------
a('FB_DL_SulfuricContactTowerSeq','FB','DL_Process','F1',True,'接触法转化器分段温控与转化段切换状态机；入参afBedTemp/fSo2Inlet/fO2Ratio，出参bBedReady/fBedTrimOut/eState')
a('FC_DL_SulfuricConversionRateCalc','FC','DL_Process','F1',False,'SO2分段平衡转化率与平衡限幅(含温度补偿)；入参afBedTemp/fSo2In/fO2In，出参fConvRate/fEquilLimit')
a('FB_DL_SulfuricAbsorptionAcidLoopSeq','FB','DL_Process','F1',False,'吸收塔循环酸浓度调节与串酸切换时序；入参fAcidStrength/fAcidTemp/fAcidFlow，出参fMakeupValveOut/eState')
a('FC_DL_SulfuricAcidDilutionCalc','FC','DL_Process','F1',False,'浓硫酸稀释加水量与混合温升平衡；入参fAcidMass/fC1/fC2/fT0，出参fWaterAdd/fTmixEst')
a('FC_DL_SulfuricAcidDensityConcCalc','FC','DL_Process','F1',False,'硫酸浓度-密度-冰点三元换算(20C基准)；入参fDensity/fTemp/eMode，出参fConcPct/fFreezeC')
a('FB_DL_NitricAbsorberTraySeq','FB','DL_Process','F1',False,'硝酸吸收塔塔板冷却水与液位分段时序；入参afTrayLevel/fCwTemp/fAbsPress，出参fCwValveOut/bTrayOk')
a('FC_DL_NitricAbsorptionYieldCalc','FC','DL_Process','F1',False,'硝酸吸收率与NOx出口平衡核算；入参fNoxIn/fNoxOut/fFlueFlow/fAbsPress，出参fAbsYield/fNo2Share')
a('FB_DL_NitricTailGasScrSeq','FB','DL_Process','F1',True,'尾气SCR脱硝喷氨-吹扫-温窗联锁状态机；入参fNoxOut/fFlueTemp/fNh3Press，出参fNh3ValveOut/bScrPermit/eState')
a('FC_DL_NitricAmmoniaSlipCalc','FC','DL_Process','F1',False,'氨逃逸与喷氨摩尔比NSR计算；入参fNoxIn/fNh3Dosed/fFlueFlow，出参fNsr/fSlipPpm')
a('FB_DL_NitricAcidBleachSeq','FB','DL_Process','F1',False,'硝酸漂白塔脱NO2空气量与终点判定时序；入参fNo2Resid/fAirFlow/fBleachTemp，出参fAirValveOut/bBleachDone')

# ---------- F2 LNG ----------
a('FB_DL_LngMrCompositionTrimSeq','FB','DL_Device','F2',True,'混合冷剂配比(N2/CH4/C2/C3/iC4)多阀调节状态机；入参afMolPct/afMolPctSp/fSuctionPress，出参afTrimOut/bStable')
a('FC_DL_LngMrEnthalpyCalc','FC','DL_Device','F2',False,'混合冷剂泡露点与单位制冷量估算；入参afMolPct/fPress/fTemp，出参fRefCapacity/fDewC/fBubbleC')
a('FB_DL_LngBogRecondenserSeq','FB','DL_Device','F2',True,'BOG再冷凝器液位-压力-负荷协调状态机；入参fBogFlow/fCondLevel/fCondPress，出参fLiquidValveOut/bTripLatch/eState')
a('FC_DL_LngBogRateCalc','FC','DL_Device','F2',False,'BOG产生量(漏热+卸料闪蒸+置换)估算；入参fTankVol/fFillPct/fAmbTemp/fFlashRatio，出参fBogNm3h')
a('FB_DL_LngLoadingArmSeq','FB','DL_Device','F2',False,'槽车卸料臂对接-预冷-卸料-吹扫-脱离时序；入参bQcOk/bEsdOk/fArmAngle，出参fArmCmd/bPerfLatch/eState')
a('FC_DL_LngVaporReturnBalanceCalc','FC','DL_Device','F2',False,'卸料回气量与槽车压力平衡核算；入参fLiquidFlow/fVaporFlow/fTruckPress，出参fReturnNeed/fPressDev')
a('FB_DL_LngSubmergedPumpSeq','FB','DL_Device','F2',False,'潜液泵防汽蚀启停与最小淹没深度判定；入参fPumpLevel/fNpshAvail/fMotorCurrent，出参bPumpRun/fSpeedOut/bCavLatch')
a('FC_DL_LngStratificationIndexCalc','FC','DL_Device','F2',False,'储罐分层与翻滚判据(密度差x层高)；入参afDensity/afLayerH/fHeatIn，出参fStratIndex/bRolloverRisk')
a('FB_DL_LngRegasVaporizerSeq','FB','DL_Device','F2',False,'再气化器出口温控与海水/空温列切换；入参fOutletTemp/fSeawaterTemp/fGasFlow，出参fHeatValveOut/bSwitchReq')
a('FC_DL_LngTankHeatLeakCalc','FC','DL_Device','F2',False,'储罐日蒸发率BOR(漏热+绝热层)核算；入参fArea/fInsulK/fDeltaT/fLatentH，出参fHeatLeakW/fBorPct')

# ---------- F3 冻干/灭菌 ----------
a('FB_DL_LyophilStopperingSeq','FB','DL_Device','F3',True,'真空/充氮压塞(搁板下压+液压保持+泄漏判定)状态机；入参fChamberPress/fShelfPos/fHydPress，出参bStopperDone/fN2ValveOut/eState')
a('FC_DL_LyophilCollapseTempCalc','FC','DL_Device','F3',False,'崩解温度判据(电阻法拐点+冰晶软化)；入参afProdTemp/afResistance/afRampRate，出参fTgCollapse/bRisk')
a('FB_DL_LyophilCondenserThawSeq','FB','DL_Device','F3',True,'冷阱化霜-排水-复抽真空-复压时序；入参fCondTemp/fCondPress/fDefrostTemp，出参fDefrostValveOut/bReadyToRun/eState')
a('FC_DL_LyophilVialIceLoadCalc','FC','DL_Device','F3',False,'西林瓶冰层质量与冷阱负荷估算；入参nVialCount/fFillVol/fSolidPct/fIceDensity，出参fIceMass/fCondLoadKw')
a('FB_DL_LyophilVialLoadSeq','FB','DL_Device','F3',False,'小门进出料与搁板就位联锁时序；入参bDoorClosed/bShelfHome/bVialPresent，出参bLoadPermit/bShelfCmd/eState')
a('FC_DL_LyophilN2BleedValveCalc','FC','DL_Device','F3',False,'掺气微压N2补气阀位(前馈+死区)计算；入参fPressAct/fPressSp/fLeakRate，出参fN2ValveOut/bInBand')
a('FB_DL_AutoclaveNelsonPurgeSeq','FB','DL_Device','F3',False,'灭菌釜空气排除(Nelson曲线判据)与升温许可时序；入参fChamberTemp/fChamberPress/fDrainTemp，出参bAirRemoved/fSteamValveOut/eState')
a('FC_DL_AutoclaveF0AccumCalc','FC','DL_Device','F3',False,'F0灭菌强度累计(121.1C基准z=10C)；入参fChamberTemp/fSampleDt，出参fF0/fF0Rate')
a('FB_DL_AutoclaveCipDrainSeq','FB','DL_Device','F3',False,'灭菌釜CIP排水-降温-保压冷却时序；入参bCipReq/fChamberTemp/fSumpLevel，出参bDrainCmd/fCoolValveOut/eState')
a('FC_DL_SipSteamQualityCalc','FC','DL_Device','F3',False,'纯蒸汽干度与不凝性气体判据(EN285口径)；入参fSteamTemp/fSteamPress/fNcgRise，出参fDryness/fNcgPct/bPass')

# ---------- F4 黑液碱回收 ----------
a('FB_DL_BlackLiquorEvapTrainSeq','FB','DL_Algo','F4',True,'多效蒸发效体投用/切出与出效固形物终点时序；入参afEffectTemp/afSolids/fVacuum，出参afSteamValveOut/bTargetReached/eState')
a('FC_DL_BlackLiquorSolidsCalc','FC','DL_Algo','F4',False,'黑液固形物浓度(密度-温度-碱比补偿)；入参fDensity/fLiquorTemp/fAlkaliRatio，出参fSolidsPct')
a('FB_DL_GreenLiquorCausticizingSeq','FB','DL_Algo','F4',True,'苛化-澄清-过滤三段时序与过量灰补加；入参fGreenLiquorFlow/fLimeDose/fCausticity，出参fLimeValveOut/bSettleDone/eState')
a('FC_DL_GreenLiquorCausticityCalc','FC','DL_Algo','F4',False,'苛化度核算(滴定等效碱)；入参fOhConc/fCo3Conc/fTitreVol，出参fCausticityPct')
a('FB_DL_SmeltDissolvingTankSeq','FB','DL_Algo','F4',False,'熔融物溶解槽注水-爆鸣防护-搅拌时序；入参fTankLevel/fSmeltTemp/fGasDetect，出参fWaterValveOut/bExplosionLatch/eState')
a('FC_DL_SmeltDissolvingDilutionCalc','FC','DL_Algo','F4',False,'熔融物溶解稀释比与绿液碱浓达标量；入参fSmeltMass/fSmeltAlkali/fTargetConc，出参fWaterAdd/fGreenLiquorVol')
a('FC_DL_LimeKilnReburnRatioCalc','FC','DL_Algo','F4',False,'石灰窑回烧配比与有效钙估算；入参fLimeFeed/fCaco3Pct/fKilnTemp，出参fReburnRatio/fActiveCao')
a('FC_DL_GreenLiquorSulfidityCalc','FC','DL_Algo','F4',False,'绿液硫化度与还原硫分配；入参fNa2s/fNaoh/fTotalTitre，出参fSulfidityPct/fRedSulfur')
a('FB_DL_RecoveryBoilerDraftSeq','FB','DL_Algo','F4',False,'碱回收炉送风配比与黑液喷枪吹扫时序；入参fO2Outlet/fFurnaceDraft/fLiquorPress，出参afFdFanOut/fNozzlePurgeOut')
a('FC_DL_BlackLiquorHeatingValueCalc','FC','DL_Algo','F4',False,'黑液绝干发热量(固形物+残碱贡献)核算；入参fSolidsPct/fOrganicsPct/fAlkaliPct，出参fHhvMjkg/fSteamPotential')

# ---------- F5 皮革鞣制 ----------
a('FC_DL_ChromeTanBasicityCalc','FC','DL_Base','F5',False,'铬鞣液碱度与纯碱/还原糖配比；入参fCr2o3/fBasicitySp/fLiquorVol，出参fSodaDose/fSugarDose/fBasicityAct')
a('FC_DL_VegTanLiquorCalc','FC','DL_Base','F5',False,'植鞣液浓度与栲胶补加量配比；入参fTanninPct/fLiquorVol/fBathTemp，出参fExtractDose/fBaumeEst')
a('FC_DL_TanPhGradientCalc','FC','DL_Base','F5',False,'鞣制pH梯度与分段加酸量核算；入参fPhStart/fPhTarget/fBathVol，出参fAcidDose/fPhRamp')
a('FB_DL_TanDrumDoseSeq','FB','DL_Base','F5',False,'转鼓分段加料(水-酸-鞣剂-提碱)时序与液比联锁；入参bStart/fLiquorRatio/fPhAct，出参bDoseDone/fPumpCmd/eState')

REJECT = [
 ('FB_DL_LyophilSublimationRateCalc', 'FC_DL_LyoSublimationRateCalc', '同义近件(升华速率计算)，R91 已入 DL_Process'),
 ('FC_DL_LyophilPrimaryDryingTimeCalc', 'FC_DL_LyoPrimaryDryingTimeCalc', '同义近件(一次干燥时长)，R91 已入'),
 ('FB_DL_LyophilVacuumPullSeq', 'FB_DL_LyoVacuumPullSeq', '同义近件(抽真空时序)，R91 已入'),
 ('FB_DL_LyophilShelfHeatDutyCalc', 'FC_DL_LyoShelfHeatDutyCalc', '同义近件(搁板热负荷)，R91 已入'),
 ('FB_DL_SipChamberSterilSeq', 'FB_DL_SipLineSterilSeq', '族级冲突：SIP 灭菌时序+FB_DL_AutoclaveSterilSeq 双邻件'),
 ('FB_DL_AutoclaveLeakRateCalc', 'FB_DL_ChamberLeakRate', '同参同量纲(压升法泄漏率回归斜率)'),
 ('FB_DL_LngColdBoxCooldownSeq', 'FB_DL_AsuColdBoxCooldownSeq', '族级近似：空分冷箱降温时序已占同语义槽位'),
 ('FB_DL_SulfuricAbsorberLevelSeq', 'FB_DL_FgdAbsorberLevelSeq', '近件同型(吸收塔液位时序)，改走酸浓回路'),
 ('FC_DL_LeatherTanRatioCalc', 'F5 族内', '族内语义重叠：与铬鞣/植鞣两件配比重复，拆为两件'),
]

def toks(n):
    b = n.replace('FB_DL_', '').replace('FC_DL_', '')
    return set(t for t in re.findall('[A-Z][a-z0-9]*|[A-Z]+(?![a-z])', b) if len(t) > 2)

names = [x['name'] for x in N]
cnt = collections.Counter(names)
selfdup = {k: v for k, v in cnt.items() if v > 1}
dupr = [n for n in names if n in C]
dupd = [n for n in names if n in disk]
badpref = [n for n in names if not (n.startswith('FB_DL_') or n.startswith('FC_DL_'))]
catcnt = collections.Counter(x['cat'] for x in N)
famcnt = collections.Counter(x['family'] for x in N)
c4 = collections.Counter(x['family'] for x in N if x['complex'])
# kind vs cat consistency
kbad = [x['name'] for x in N if (x['kind'] == 'FB') != x['name'].startswith('FB_')]
# semantic near-neighbour (>=2 shared meaningful tokens) vs registry
near = []
for x in N:
    t = toks(x['name'])
    hit = [n for n in C if len(t & toks(n)) >= 2]
    if hit:
        near.append((x['name'], hit[:3]))
# roots
ROOTS = ['Sulfuric','Nitric','DeNox','Lng','Bog','Recondens','LoadingArm','Regas',
         'Lyophil','Stoppering','Autoclave','Sip','BlackLiquor','GreenLiquor','Smelt',
         'RecoveryBoiler','LimeKiln','ChromeTan','VegTan','TanPh','TanDrum','Vaporizer','HeatLeak']
roots = {r: [n for n in C if r.lower() in n.lower()] for r in ROOTS}

out = dict(round='R104', total=len(N), items=[dict(no=i + 1, **x) for i, x in enumerate(N)])
os.makedirs('_Staging_Raw/2026-12-01', exist_ok=True)
json.dump(out, open('_Staging_Raw/2026-12-01/R104_TARGETS.json', 'w', encoding='utf-8'),
          ensure_ascii=False, indent=1)

print('TOTAL', len(N), 'UNIQUE', len(set(names)))
print('dup_registry', dupr, 'dup_disk', dupd, 'dup_self', selfdup, 'bad_prefix', badpref, 'kind_mismatch', kbad)
print('cat', dict(catcnt))
print('fam', dict(famcnt))
print('C4 per fam', dict(c4), 'C4 total', sum(c4.values()))
print('disk_not_reg', len(set(disk) - set(C)), 'reg_not_disk', len(set(C) - set(disk)))
print('--- near-neighbour (>=2 token) ---')
for n, h in near:
    print('  ', n, '->', h)
print('--- root saturation (existing registry hits) ---')
for r, h in roots.items():
    print('  %-14s %3d %s' % (r, len(h), h[:3]))
print('--- rejects ---')
for r in REJECT:
    print('  ', r[0], '|', r[1], '|', r[2])
