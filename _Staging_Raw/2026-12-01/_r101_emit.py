# -*- coding: utf-8 -*-
import json, os
os.chdir(r'C:\Library')
rows = [
(1,'FC_DL_RovingHankCountCalc','DL_MathData','FC_DL_','粗纱公制支数(Nm)与特数(tex)互算并做重量偏差补偿','自研原创/行业族-棉纺',1,1,'简单'),
(2,'FC_DL_RingSpindleSpeedCalc','DL_MathData','FC_DL_','环锭锭速与卷绕线速换算（含锭盘滑溜率修正）','自研原创/行业族-棉纺',1,1,'简单'),
(3,'FC_DL_CardingSliverWeightCalc','DL_MathData','FC_DL_','梳棉生条定量(g/5m)与牵伸倍数换算','自研原创/行业族-棉纺',1,1,'简单'),
(4,'FC_DL_WeavingWeftDensityCalc','DL_MathData','FC_DL_','纬密(根/10cm)与筘号、坯布幅宽换算','自研原创/行业族-棉纺',1,1,'简单'),
(5,'FB_DL_SliverCardingFeedCtrl','DL_Algo','FB_DL_','梳棉机给棉罗拉单环PID（棉层厚度反馈）','自研原创/行业族-棉纺',2,1,'简单'),
(6,'FB_DL_RingFrameYarnBreakWatch','DL_Device','FB_DL_','单锭断纱检测与锭子停转单状态机（含确认延时）','自研原创/行业族-棉纺',2,1,'简单'),
(7,'FB_DL_CreelYarnTensionCtrl','DL_Motion','FB_DL_','整经筒子架纱线张力单环（含张力锥度给定）','自研原创/行业族-棉纺',2,1,'简单'),
(8,'FB_DL_LoomLetOffTensionCtrl','DL_Motion','FB_DL_','织机送经张力单环（经轴退绕直径前馈补偿）','自研原创/行业族-棉纺',2,1,'简单'),
(9,'FB_DL_RingSpinningDoffCycleSeq','DL_Process','FB_DL_','环锭纺集体落纱全顺控：落纱定位→锭子刹车→纲领板下移→抓管→生头→复位，含中途急停与断点续行','自研原创/行业族-棉纺',4,1,'复杂'),
(10,'FB_DL_LoomWeavePatternChangeoverSeq','DL_Process','FB_DL_','织机品种更换配方切换顺控：纬密/经密/引纬时序/卷取比四组配方装载校验+在机品种安全退绕','自研原创/行业族-棉纺',3,1,'复杂'),
(11,'FC_DL_StarchSlurryBaumeCalc','DL_MathData','FC_DL_','淀粉乳波美度(°Bé)与密度、干物含量互算','自研原创/行业族-淀粉糖',1,2,'简单'),
(12,'FC_DL_StarchLiquefactionDeCalc','DL_MathData','FC_DL_','液化DE值由还原糖与干物反算（含喷射液化温降修正）','自研原创/行业族-淀粉糖',1,2,'简单'),
(13,'FC_DL_SaccharificationSugarBalanceCalc','DL_MathData','FC_DL_','糖化段糖分平衡与理论收率换算（DX/DP2/DP3组分加权）','自研原创/行业族-淀粉糖',1,2,'简单'),
(14,'FC_DL_GlucoseSyrupBrixCompCalc','DL_MathData','FC_DL_','葡萄糖浆折光锤度温度补偿（20℃标准值折算）','自研原创/行业族-淀粉糖',2,2,'简单'),
(15,'FC_DL_StarchSlurryFinenessCalc','DL_MathData','FC_DL_','淀粉乳细度（200目通过率）与筛余加权统计','自研原创/行业族-淀粉糖',1,2,'简单'),
(16,'FB_DL_StarchJetCookerTempCtrl','DL_Algo','FB_DL_','喷射液化器出口温度单环PID（蒸汽阀限幅+无扰切换）','自研原创/行业族-淀粉糖',2,2,'简单'),
(17,'FB_DL_GlutenSeparatorFeedCtrl','DL_Device','FB_DL_','麸质分离机（卧螺）进料量随差转速联动单环','自研原创/行业族-淀粉糖',2,2,'简单'),
(18,'FB_DL_SyrupEvaporatorLevelCtrl','DL_Algo','FB_DL_','糖浆多效蒸发器液位单环（防干锅+结垢降载）','自研原创/行业族-淀粉糖',2,2,'简单'),
(19,'FB_DL_StarchSaccharificationBatchSeq','DL_Process','FB_DL_','糖化批次多段顺控：进料配比→pH调节→酶添加→升温保压→灭酶→冷却出料，含各段超时与安全回退','自研原创/行业族-淀粉糖',4,2,'复杂'),
(20,'FB_DL_GlucoseIonExchangeRegenSeq','DL_Process','FB_DL_','离交树脂再生配方切换顺控：反洗→再生→置换→正洗→备用，双塔交替与酸碱计量联锁','自研原创/行业族-淀粉糖',3,2,'复杂'),
(21,'FC_DL_CableStrandingLayLengthCalc','DL_MathData','FC_DL_','绞线节距长度与节径比换算（含绞入率修正）','自研原创/行业族-线缆',1,3,'简单'),
(22,'FC_DL_CableConductorResistanceCalc','DL_MathData','FC_DL_','导体直流电阻（20℃折算）与绞合系数换算','自研原创/行业族-线缆',1,3,'简单'),
(23,'FC_DL_CableInsulationWallCalc','DL_MathData','FC_DL_','绝缘厚度由外径与导体直径反算+最薄点判定','自研原创/行业族-线缆',1,3,'简单'),
(24,'FC_DL_CableArmoringWirePitchCalc','DL_MathData','FC_DL_','钢丝铠装节距与覆盖率换算（含缠绕角）','自研原创/行业族-线缆',1,3,'简单'),
(25,'FB_DL_CablePayoffTensionCtrl','DL_Motion','FB_DL_','放线架张力单环（线盘直径递减前馈+断线急停）','自研原创/行业族-线缆',2,3,'简单'),
(26,'FB_DL_CableTapingHeadSyncCtrl','DL_Motion','FB_DL_','绕包带头与线速电子同步（搭盖率闭环）','自研原创/行业族-线缆',2,3,'简单'),
(27,'FB_DL_CableSheathCrossheadTempCtrl','DL_Algo','FB_DL_','护套挤出机十字机头温区单环PID（超温降载）','自研原创/行业族-线缆',2,3,'简单'),
(28,'FB_DL_CableAccumulatorLoopCtrl','DL_Device','FB_DL_','储线器张力臂位置单环（换盘不停车缓冲）','自研原创/行业族-线缆',2,3,'简单'),
(29,'FB_DL_CableSheathLineStartupSeq','DL_Process','FB_DL_','护套线开机顺控：预热→螺杆升温→排料→引线过模→水槽/牵引同步→收线，含各区温度未达禁止挤出联锁','自研原创/行业族-线缆',4,3,'复杂'),
(30,'FB_DL_CableSizeChangeoverSeq','DL_Process','FB_DL_','换规（换模）配方切换顺控：停机→排空→换模确认→新规格参数装载→首件测量放行','自研原创/行业族-线缆',3,3,'复杂'),
(31,'FC_DL_MdfFiberResinRatioCalc','DL_MathData','FC_DL_','纤维施胶比（绝干树脂/绝干纤维）与胶耗换算','自研原创/行业族-人造板',1,4,'简单'),
(32,'FC_DL_MdfMatDensityCalc','DL_MathData','FC_DL_','板坯铺装密度由定量、含水率与厚度换算','自研原创/行业族-人造板',1,4,'简单'),
(33,'FC_DL_MdfHotpressCureFactorCalc','DL_MathData','FC_DL_','热压固化因子（温度-时间等效）换算与判定','自研原创/行业族-人造板',2,4,'简单'),
(34,'FC_DL_MdfBoardThicknessDevCalc','DL_MathData','FC_DL_','板厚偏差在线统计（均值/极差/Cpk简化）','自研原创/行业族-人造板',2,4,'简单'),
(35,'FB_DL_MdfMatformerMatHeightCtrl','DL_Process','FB_DL_','铺装机板坯高度单环（铺装带速联动）','自研原创/行业族-人造板',2,4,'简单'),
(36,'FB_DL_MdfPrepressBeltTrackingCtrl','DL_Motion','FB_DL_','预压机钢带纠偏单环（边部检测+死区）','自研原创/行业族-人造板',2,4,'简单'),
(37,'FB_DL_MdfSanderDustExtractCtrl','DL_Device','FB_DL_','砂光机除尘压差控制（脉冲清灰单状态机）','自研原创/行业族-人造板',2,4,'简单'),
(38,'FB_DL_MdfCoolingStarWheelCtrl','DL_Device','FB_DL_','冷却翻板星轮节拍单状态机（堵板检测）','自研原创/行业族-人造板',2,4,'简单'),
(39,'FB_DL_MdfHotpressCycleSeq','DL_Process','FB_DL_','热压机周期顺控：装板→闭合→排气→保压→卸压→出板，含垫板超温与合模不到位联锁、中途退让','自研原创/行业族-人造板',4,4,'复杂'),
(40,'FB_DL_MdfResinRecipeChangeoverSeq','DL_Process','FB_DL_','施胶配方切换顺控：胶种/固化剂/防水剂三路计量切换+管路置换+首板取样放行','自研原创/行业族-人造板',3,4,'复杂'),
]
out = []
for no, name, cat, pre, fn, tag, cx, batch, tier in rows:
    out.append({'no': no, 'name': name, 'category': cat, 'prefix': pre,
                'function': fn, 'source_tag': tag, 'complexity': cx,
                'batch': batch, 'tier': tier})
assert len(out) == 40
assert [o['no'] for o in out] == list(range(1, 41))
assert len({o['name'].lower() for o in out}) == 40
p = r'_Staging_Raw\2026-12-01\r101_targets.json'
json.dump(out, open(p, 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
from collections import Counter
print('written', p, len(out))
print('complex', sum(1 for o in out if o['tier'] == '复杂'), 'simple', sum(1 for o in out if o['tier'] == '简单'))
print('C-dist', Counter(o['complexity'] for o in out))
print('batch-dist', Counter(o['batch'] for o in out))
print('cat-dist', Counter(o['category'] for o in out))
