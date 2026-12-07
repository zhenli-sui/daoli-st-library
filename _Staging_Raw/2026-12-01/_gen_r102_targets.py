# -*- coding: utf-8 -*-
import json, io
from collections import Counter

rows = [
(1,"FC_DL_BofOxygenFlowCalc","DL_MathData","FC_DL_","按炉容、入炉铁水碳与目标碳折算吹氧流量与累积氧量(Nm3/h, Nm3)","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(2,"FC_DL_BofFluxChargeCalc","DL_MathData","FC_DL_","按炉容、目标碱度与铁水硅量折算石灰/白云石/萤石配料量(kg)","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(3,"FC_DL_BofOffGasHeatCalc","DL_MathData","FC_DL_","由转炉煤气 CO/CO2 组分与流量折算 CO 当量、回收热值与可回收判据","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(4,"FC_DL_BofDecarbRateCalc","DL_Algo","FC_DL_","脱碳速率一阶指数衰减模型：由当前碳与目标碳反算吹炼剩余时间","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(5,"FC_DL_BofTapTempPredict","DL_Algo","FC_DL_","出钢温度热平衡预测：铁水显热-废钢熔化潜热-渣料吸热-吹炼温升简化热平衡","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(6,"FB_DL_BofLanceHeightCtrl","DL_Algo","FB_DL_","氧枪枪位单环闭环：给定枪位与流量前馈，含死区、速率限幅与超时保持","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(7,"FB_DL_BofLadleTiltAxisLimit","DL_Motion","FB_DL_","钢包倾动轴运动封装：位置指令限幅、软限位、速度斜坡与堵转超时保护","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(8,"FB_DL_BofSubLanceProbeSeq","DL_Device","FB_DL_","副枪测温取样动作时序：下降-吹氮-测温-取样-提升，含探头到位与超时兜底","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(9,"FB_DL_BofAlloyAddSeq","DL_Process","FB_DL_","合金加料顺控：料仓选择-称量-振打-投料-归零确认，多仓顺序与偏差报警","自研原创/行业族-转炉炼钢","C2","BofSteel","simple"),
(10,"FB_DL_BofBlowCycleSeq","DL_Process","FB_DL_","转炉吹炼全周期状态机：准备-兑铁-吹炼-测温取样-补吹-出钢-溅渣-复位，19 项错误码","自研原创/行业族-转炉炼钢","C4","BofSteel","complex"),
(11,"FC_DL_GalvPickleAcidCalc","DL_MathData","FC_DL_","酸洗槽游离酸与亚铁离子物料平衡：按过钢量与酸耗折算补酸/排酸量(L/h)","自研原创/行业族-热镀锌酸洗","C2","GalvLine","simple"),
(12,"FC_DL_GalvFumeExhaustCalc","DL_MathData","FC_DL_","酸雾槽边排风量与槽面风速折算，按槽宽/槽长/罩型参数化给出风机档位建议(m3/h)","自研原创/行业族-热镀锌酸洗","C2","GalvLine","simple"),
(13,"FC_DL_GalvCoatingMassCalc","DL_MathData","FC_DL_","气刀抹拭镀层重量模型：按线速、气刀压力、刀唇间隙与带钢宽度折算双面克重(g/m2)","自研原创/行业族-热镀锌酸洗","C2","GalvLine","simple"),
(14,"FC_DL_GalvStripTempDropCalc","DL_MathData","FC_DL_","带钢自炉鼻至锌锅的辐射加对流温降计算与入锅温度校核（单位换算型）","自研原创/行业族-热镀锌酸洗","C1","GalvLine","simple"),
(15,"FC_DL_GalvZincDrossCalc","DL_Algo","FC_DL_","锌渣/锌灰生成速率模型：按锅温、铝含量、带入铁量与线速估算渣量(kg/h)","自研原创/行业族-热镀锌酸洗","C2","GalvLine","simple"),
(16,"FB_DL_GalvZincPotTempCtrl","DL_Algo","FB_DL_","锌锅三区感应加热温度闭环：三路独立 PID 加锅温上限联锁与功率分配","自研原创/行业族-热镀锌酸洗","C2","GalvLine","simple"),
(17,"FB_DL_GalvWiperGapCtrl","DL_Device","FB_DL_","气刀刀唇间隙与气腔压力伺服：双面独立给定、间隙反馈校验与卡涩保护","自研原创/行业族-热镀锌酸洗","C2","GalvLine","simple"),
(18,"FB_DL_GalvSinkRollSealGuard","DL_Device","FB_DL_","沉没辊轴封与锌液位联合保护：密封气压差、轴承温度、液位三取二判据与分级报警","自研原创/行业族-热镀锌酸洗","C2","GalvLine","simple"),
(19,"FB_DL_GalvLineSpeedChainLimit","DL_Motion","FB_DL_","全线速度链同步封装：入口/炉区/镀锌/出口多轴给定一致性校验与统一降速限幅","自研原创/行业族-热镀锌酸洗","C2","GalvLine","simple"),
(20,"FB_DL_GalvPickleRinseSeq","DL_Process","FB_DL_","酸洗-漂洗-烘干段序控状态机：槽液循环、挤干辊、补水、烘干升温 14 步 12 项错误码","自研原创/行业族-热镀锌酸洗","C3","GalvLine","complex"),
(21,"FC_DL_GasifSlurryConcCalc","DL_MathData","FC_DL_","煤浆浓度与密度、流量互算，含固含量与添加剂折算（1~3 组分参数化）","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(22,"FC_DL_GasifOxygenCoalRatioCalc","DL_MathData","FC_DL_","氧煤比与理论氧量计算：按煤质热值、氧纯度与负荷折算氧量(Nm3/h)","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(23,"FC_DL_GasifSyngasH2CoCalc","DL_MathData","FC_DL_","合成气组分归一与 H2/CO 比计算：8 组分数组输入、惰性气累计","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(24,"FC_DL_GasifCarbonConvCalc","DL_Algo","FC_DL_","由渣样含碳、飞灰含碳与产气量反算碳转化率(%)及未转化损失","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(25,"FC_DL_GasifSlagViscosityCalc","DL_Algo","FC_DL_","渣黏度与温度操作窗口：按 SiO2/Al2O3/CaO/FeO 组分估算临界温度与裕度","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(26,"FB_DL_GasifBurnerO2Trim","DL_Algo","FB_DL_","烧嘴氧量配比闭环：氧煤比主控加合成气组分反馈修正，含配比限幅与速率限制","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(27,"FB_DL_GasifLockHopperSeq","DL_Device","FB_DL_","锁斗煤粉加压输送时序：泄压-装料-加压-均压-排料多罐轮换，阀位校验与超时兜底","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(28,"FB_DL_GasifSlagWaterGuard","DL_Device","FB_DL_","渣水池液位与捞渣机联锁保护：双液位偏差、低低液位停泵、捞渣机堵转跳车","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(29,"FB_DL_GasifAnalyzerValidGuard","DL_Base","FB_DL_","在线分析仪有效性校验与保持：量程越界、漂移、响应超时判定后维持上一有效值","自研原创/行业族-煤气化","C2","GasifUnit","simple"),
(30,"FB_DL_GasifHeatupSeq","DL_Process","FB_DL_","气化炉烘炉-升温-投料状态机：点火-恒温-升温跟随-投料切换-切气，16 步 15 项错误码","自研原创/行业族-煤气化","C4","GasifUnit","complex"),
(31,"FC_DL_GrainAirflowPerTonCalc","DL_MathData","FC_DL_","单位通风量换算：总风量除粮堆质量(m3/h·t)与换气次数，含仓容几何换算","自研原创/行业族-粮食仓储","C1","GrainStore","simple"),
(32,"FC_DL_GrainEquilMoistureCalc","DL_Algo","FC_DL_","粮食平衡水分经验式计算：按粮种枚举、仓温、相对湿度查算并线性插值","自研原创/行业族-粮食仓储","C2","GrainStore","simple"),
(33,"FC_DL_GrainTempGradientCalc","DL_MathData","FC_DL_","粮堆分层温度梯度计算：多层测点数组归一、层间梯度与结露风险指数输出","自研原创/行业族-粮食仓储","C2","GrainStore","simple"),
(34,"FC_DL_GrainVentCriteriaCalc","DL_Algo","FC_DL_","通风适宜性判定：粮温、气温、露点差、平衡水分四判据组合输出可通风标志与推荐时长","自研原创/行业族-粮食仓储","C2","GrainStore","simple"),
(35,"FB_DL_GrainVentFanBankCtrl","DL_Algo","FB_DL_","通风机组群控：多风机轮换均压、运行小时均衡、压差反馈分档投切","自研原创/行业族-粮食仓储","C2","GrainStore","simple"),
(36,"FB_DL_GrainFumigationInterlock","DL_Base","FB_DL_","熏蒸作业互锁：挂牌期间禁通风、禁进出仓、禁风机启动，含解除条件与双重确认","自研原创/行业族-粮食仓储","C2","GrainStore","simple"),
(37,"FB_DL_GrainShrinkLossGuard","DL_Base","FB_DL_","储藏损耗与干物质损失监视：按出入库计量差与水分修正折算损耗率并超限报警","自研原创/行业族-粮食仓储","C1","GrainStore","simple"),
(38,"FB_DL_GrainDustExplosionGuard","DL_Base","FB_DL_","粮食粉尘防爆联锁：除尘器压差、火花探测、泄爆阀与输送机停机四路联锁与分级报警","自研原创/行业族-粮食仓储","C2","GrainStore","simple"),
(39,"FB_DL_GrainDischargeScrewAxis","DL_Motion","FB_DL_","出仓螺旋输送轴运动封装：软启停斜坡、力矩限幅、堵料反转脱困与运行统计","自研原创/行业族-粮食仓储","C2","GrainStore","simple"),
(40,"FB_DL_GrainVentCycleSeq","DL_Process","FB_DL_","分阶段通风周期状态机：预通风-主通风-间歇-降温-停机 12 步，含窗口失效中断与续行","自研原创/行业族-粮食仓储","C3","GrainStore","complex"),
]

out = [dict(no=r[0], name=r[1], category=r[2], prefix=r[3], function=r[4],
            source_tag=r[5], complexity=r[6], batch=r[7], tier=r[8]) for r in rows]

assert len(out) == 40 and [o["no"] for o in out] == list(range(1, 41))
json.dump(out, io.open("r102_targets.json", "w", encoding="utf-8"), ensure_ascii=False, indent=2)

low = [l.lower() for l in io.open("_names_r102.txt", encoding="utf-8").read().split()]
names = [o["name"] for o in out]
print("cat", Counter(o["category"] for o in out))
print("cx", Counter(o["complexity"] for o in out))
print("tier", Counter(o["tier"] for o in out))
print("batch", Counter(o["batch"] for o in out))
print("uniq", len(set(names)))
print("collide", [n for n in names if n.lower() in low])
print("prefix_ok", all(n.startswith("FC_DL_") or n.startswith("FB_DL_") for n in names))
