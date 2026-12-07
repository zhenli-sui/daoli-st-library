import json, difflib, os, glob

d = json.load(open('INDEX_REGISTRY.json', encoding='utf-8'))
items = d if isinstance(d, list) else d.get('components', [])
names = [x['name'] for x in items]
lown = {n.lower(): n for n in names}

plan = [
 (1,'FC_DL_MecanumWheelInverseCalc','DL_Motion','FC_DL','麦轮底盘逆运动学：给定vx/vy/omega求四轮线速度','C2','简单','A'),
 (2,'FC_DL_MecanumWheelForwardCalc','DL_Motion','FC_DL','麦轮底盘正运动学：四轮线速度合成底盘速度','C2','简单','A'),
 (3,'FC_DL_DiffDriveOdometryCalc','DL_Motion','FC_DL','差速轮里程计增量：左右轮增量求位姿增量','C2','简单','A'),
 (4,'FC_DL_PurePursuitCurvatureCalc','DL_Motion','FC_DL','纯追踪曲率：预瞄点横向偏差求曲率','C2','简单','A'),
 (5,'FC_DL_StanleySteerAngleCalc','DL_Motion','FC_DL','Stanley前轮转角：航向偏差加横向偏差','C2','简单','A'),
 (6,'FC_DL_AckermannSteerPairCalc','DL_Motion','FC_DL','阿克曼内外轮转角分解','C2','简单','A'),
 (7,'FC_DL_WheelSlipRatioCalc','DL_Motion','FC_DL','轮速滑移率与打滑判定','C2','简单','A'),
 (8,'FC_DL_AgvSpeedLimitProfileCalc','DL_Motion','FC_DL','路径曲率限速包络','C2','简单','A'),
 (9,'FC_DL_AgvChargeDockAlignCalc','DL_Motion','FC_DL','充电桩对接横向与角度偏差及对准量','C2','简单','A'),
 (10,'FB_DL_AgvPathTrackSeq','DL_Motion','FB_DL','AGV路径跟踪状态机：对准/跟踪/避让/对接/故障','C4','复杂','A'),
 (11,'FC_DL_PotlineBathRatioCalc','DL_Process','FC_DL','铝电解电解质分子比NaF/AlF3折算','C2','简单','B'),
 (12,'FC_DL_PotlineAluminaFeedRateCalc','DL_Process','FC_DL','氧化铝下料速率：按电流与效应余量','C2','简单','B'),
 (13,'FC_DL_PotlineAnodeEffectEnergyCalc','DL_Process','FC_DL','阳极效应能耗与效应系数折算','C2','简单','B'),
 (14,'FC_DL_PotlineCellVoltageBudgetCalc','DL_Process','FC_DL','槽电压分解：极化/欧姆/反电动势','C2','简单','B'),
 (15,'FC_DL_PotlineCurrentEfficiencyCalc','DL_Process','FC_DL','铝电解电流效率（法拉第）','C2','简单','B'),
 (16,'FC_DL_PotlineBathTempDeviationCalc','DL_Process','FC_DL','槽温偏离与过热度','C2','简单','B'),
 (17,'FC_DL_PotlineMetalLevelCalc','DL_Process','FC_DL','铝水平与结壳厚度推算','C2','简单','B'),
 (18,'FC_DL_PotlineBusbarShuntCalc','DL_Process','FC_DL','母线分流与单槽电流分配','C2','简单','B'),
 (19,'FC_DL_PotlineCrustBreakerEnergyCalc','DL_Process','FC_DL','打壳锤头单次冲击能耗','C2','简单','B'),
 (20,'FB_DL_PotlineAnodeChangeSeq','DL_Process','FB_DL','换极作业序列：定位/松夹/提升/退出/下极/压实/电流确认','C5','复杂','B'),
 (21,'FC_DL_BushingTempZoneCalc','DL_Device','FC_DL','漏板分区温度设定与梯度','C2','简单','C'),
 (22,'FC_DL_BushingDwellFlowCalc','DL_Device','FC_DL','漏板孔口流量（泊肃叶）','C2','简单','C'),
 (23,'FC_DL_FiberDiameterFromDrawRateCalc','DL_Device','FC_DL','拉丝速度与纤维直径换算','C2','简单','C'),
 (24,'FC_DL_WinderTraversePitchCalc','DL_Device','FC_DL','络纱排线节距与换向点','C2','简单','C'),
 (25,'FC_DL_SizeApplicatorPickupCalc','DL_Device','FC_DL','浸润剂上胶率','C2','简单','C'),
 (26,'FC_DL_StrandTensionAtWinderCalc','DL_Device','FC_DL','卷绕段丝束张力','C2','简单','C'),
 (27,'FC_DL_BushingPowerBalanceCalc','DL_Device','FC_DL','漏板电功率平衡与热损','C2','简单','C'),
 (28,'FC_DL_FiberCoolingAirflowCalc','DL_Device','FC_DL','纤维冷却风量与换热','C2','简单','C'),
 (29,'FC_DL_CakeMoistureDryCalc','DL_Device','FC_DL','原丝饼含水率与干燥时间','C2','简单','C'),
 (30,'FB_DL_BushingDrawStartSeq','DL_Device','FB_DL','拉丝启动序列：升温/滴料/引丝/上卷/提速/断丝回退','C4','复杂','C'),
 (31,'FC_DL_MashStepInfusionCalc','DL_Process','FC_DL','糖化升温步序热量与蒸汽量','C2','简单','D'),
 (32,'FC_DL_WortAerationRateCalc','DL_Process','FC_DL','冷麦汁充氧量与酵母供氧','C2','简单','D'),
 (33,'FC_DL_WortBoilEvaporationCalc','DL_Process','FC_DL','麦汁煮沸蒸发强度','C2','简单','D'),
 (34,'FC_DL_FermentAttenuationCalc','DL_Process','FC_DL','发酵表观降糖度','C2','简单','D'),
 (35,'FC_DL_YeastPitchRateCalc','DL_Process','FC_DL','酵母接种率与活菌数','C2','简单','D'),
 (36,'FC_DL_DiacetylRestWindowCalc','DL_Process','FC_DL','双乙酰还原窗口时长','C2','简单','D'),
 (37,'FC_DL_KegFillingCounterPressureCalc','DL_Process','FC_DL','桶装背压与CO2溶解度','C2','简单','D'),
 (38,'FC_DL_CipCausticStrengthCalc','DL_Process','FC_DL','CIP碱液浓度与温度折算','C2','简单','D'),
 (39,'FC_DL_BeerCoolingLoadCalc','DL_Process','FC_DL','啤酒冷负荷','C2','简单','D'),
 (40,'FB_DL_BrewFermentTempRampSeq','DL_Process','FB_DL','发酵温度阶梯序列：接种/主酵/后熟/降温/双还原','C4','复杂','D'),
]

rej, ok = [], []
for r in plan:
    nm = r[1].lower()
    if nm in lown:
        rej.append((r[1], '精确撞名', lown[nm])); continue
    close = difflib.get_close_matches(nm, list(lown), n=1, cutoff=0.90)
    if close:
        rej.append((r[1], '近似0.90+', lown[close[0]])); continue
    ok.append(r)

print('OK', len(ok), 'REJ', len(rej))
for x in rej:
    print('REJ', x)

json.dump([{'seq': r[0], 'name': r[1], 'cat': r[2], 'prefix': r[3], 'func': r[4],
            'cx': r[5], 'tier': r[6], 'fam': r[7]} for r in ok],
          open('_Staging_Raw/2026-11-25/r92_targets.json', 'w', encoding='utf-8'),
          ensure_ascii=False, indent=1)

disk = {os.path.splitext(os.path.basename(p))[0]
        for c in ['DL_Base','DL_MathData','DL_Algo','DL_Device','DL_Motion','DL_Process']
        for p in glob.glob(c + '/*.st')}
print('DISK_HIT', [r[1] for r in ok if r[1] in disk])
