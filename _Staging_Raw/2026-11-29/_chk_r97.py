# -*- coding: utf-8 -*-
import json, difflib, re
reg = json.load(open(r'C:\Library\INDEX_REGISTRY.json', encoding='utf-8'))
comps = reg['components']
byname = {c['name']: c for c in comps}
allnames = [c['name'] for c in comps]

def norm(s):
    s = re.sub(r'^(FC|FB|I|ST|E)_DL_', '', s).lower()
    return re.sub(r'[^a-z0-9]', '', s)

normmap = {}
for n in allnames:
    normmap.setdefault(norm(n), []).append(n)

cand = [
 ("FC_DL_GearMeshFreqCalc","DL_Algo"),("FC_DL_SidebandIndexCalc","DL_Algo"),
 ("FC_DL_CrestFactorCalc","DL_Algo"),("FC_DL_KeyphasorSpeedCalc","DL_Algo"),
 ("FC_DL_ShaftOrbitRatioCalc","DL_Algo"),("FC_DL_BearingFaultFreqCalc","DL_Algo"),
 ("FC_DL_VibrationSeverityCalc","DL_Algo"),("FC_DL_OrderAmplitudeNormCalc","DL_Algo"),
 ("FB_DL_EnvelopeDemodWatch","DL_Algo"),("FB_DL_GearboxVibSignatureScan","DL_Algo"),
 ("FC_DL_ElevatorDoorProfileCalc","DL_Motion"),("FC_DL_DoorObstructForceCalc","DL_Motion"),
 ("FC_DL_DoorClosingEnergyCalc","DL_Motion"),("FC_DL_ElevatorLevelOffsetCalc","DL_Motion"),
 ("FC_DL_CarLevelingZoneCalc","DL_Motion"),("FC_DL_CarDecelDistanceCalc","DL_Motion"),
 ("FC_DL_DoorDwellTimeCalc","DL_Motion"),("FB_DL_DoorReopenLatch","DL_Motion"),
 ("FC_DL_CarZoneSpeedLimitCalc","DL_Motion"),("FB_DL_ElevatorDoorCycleSeq","DL_Motion"),
 ("FC_DL_MinRefluxRatioCalc","DL_Algo"),("FC_DL_FenskeStageCalc","DL_Algo"),
 ("FC_DL_GillilandStageCalc","DL_Algo"),("FC_DL_RelativeVolatilityCalc","DL_Algo"),
 ("FC_DL_TrayMurphreeEffCalc","DL_Algo"),("FC_DL_FloodingVelocityCalc","DL_Algo"),
 ("FC_DL_TrayPressureDropCalc","DL_Algo"),("FC_DL_RefluxDutyCalc","DL_Algo"),
 ("FC_DL_FeedThermalCondCalc","DL_Algo"),("FB_DL_DistillColumnStartupSeq","DL_Algo"),
 ("FC_DL_RestartCauseClassify","DL_Base"),("FC_DL_PermitChainEval","DL_Base"),
 ("FB_DL_RetentiveParamChk","DL_Base"),("FB_DL_RestartAttemptLimiter","DL_Base"),
 ("FC_DL_PermitWaitTimeoutCalc","DL_Base"),("FB_DL_ColdStartDetect","DL_Base"),
 ("FC_DL_ShutdownOrderChk","DL_Base"),("FC_DL_RunHourPermitCalc","DL_Base"),
 ("FB_DL_PermitRevokeGuard","DL_Base"),("FB_DL_StartupSequenceGuard","DL_Base"),
 ("FC_DL_HoistSpeedDiagramCalc","DL_Motion"),("FC_DL_HoistTripTimeCalc","DL_Motion"),
 ("FC_DL_HoistOverwindMarginCalc","DL_Motion"),("FC_DL_HoistSkipPayloadCalc","DL_Motion"),
]
print("cand count", len(cand))
bad = 0
for nm, cat in cand:
    exact = nm in byname
    nin = [x for x in normmap.get(norm(nm), []) if x != nm]
    close = difflib.get_close_matches(nm, allnames, n=3, cutoff=0.80)
    flag = []
    if exact:
        flag.append("EXACT")
    if nin:
        flag.append("NORMDUP:" + ",".join(nin))
    if flag:
        bad += 1
        print("XX", nm, cat, flag)
    if close:
        print("~ ", nm, cat, "->", close)
print("--- flagged:", bad, "exact_norm_dup_zero" if bad == 0 else "HAS_DUP")

# 语义邻件：按域名关键词做内容 grep（统计 .st 正文命中）
import glob, os
files = glob.glob(r'C:\Library\DL_*\*.st')
cache = {}
for p in files:
    try:
        cache[os.path.splitext(os.path.basename(p))[0]] = open(p, encoding='utf-8', errors='ignore').read().lower()
    except Exception:
        pass
kws = ['mesh frequency', '啮合频率', 'sideband', '边频', 'crest factor', '峰值因子',
       'keyphasor', '键相', '轴心轨迹', 'orbit', 'bpfo', '轴承故障频率',
       '振动烈度', 'iso 10816', '阶次', '包络解调', 'envelope demod',
       '电梯', 'elevator', '平层', 'leveling', '门机', 'door profile', '关门动能',
       '精馏', 'distill', '回流比', 'reflux', 'fenske', 'gilliland', '塔板效率', 'murphree',
       '泛点气速', 'flooding velocity', '重启原因', 'restart cause', '运行许可', 'permit',
       '保持型', 'retentive', '冷启动', 'cold start', '提升速度图', 'hoist', '过卷', '箕斗']
for k in kws:
    hit = [n for n, t in cache.items() if k in t]
    print(f"[grep] {k:16s} {len(hit):3d} {hit[:3]}")
