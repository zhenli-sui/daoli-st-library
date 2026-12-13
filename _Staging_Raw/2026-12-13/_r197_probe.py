# -*- coding: utf-8 -*-
"""R197 起名探针：候选 (name, cat, tags) 过 GT.collide 三层比对，只留零命中。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
import _r180_gate as GT

CAND = [
    # ---- C 虚拟场景候选（14 取 14，备 12）----
    ("FC_DL_GlassMelterPullEnergy", "DL_Process",
     ["玻璃熔窑", "熔化率", "单位热耗", "池窑", "玻璃"]),
    ("FC_DL_FlashFurnaceOxygenRatio", "DL_Process",
     ["闪速熔炼", "氧料比", "铜精矿", "冰铜", "有色"]),
    ("FC_DL_GrateCoolerHeatRecover", "DL_Process",
     ["篦冷机", "热回收", "二次风", "熟料", "水泥窑"]),
    ("FC_DL_RefinerSpecificEnergy", "DL_Process",
     ["磨浆", "比能耗", "打浆度", "盘磨", "造纸"]),
    ("FC_DL_BrewhouseExtractYield", "DL_Process",
     ["糖化", "麦汁", "收得率", "浸出", "啤酒"]),
    ("FC_DL_ElectrodeCoatingLoading", "DL_Process",
     ["涂布", "面密度", "极片", "浆料", "锂电"]),
    ("FC_DL_PvModuleTempDerate", "DL_Process",
     ["光伏", "温度修正", "组件功率", "辐照", "发电"]),
    ("FC_DL_WindRotorTipSpeedRatio", "DL_Process",
     ["风电", "叶尖速比", "功率系数", "叶轮", "变桨"]),
    ("FC_DL_ColdStoreCoolingLoad", "DL_Process",
     ["冷库", "制冷负荷", "库体传热", "蒸发器", "冷链"]),
    ("FC_DL_ChlorineCtDisinfection", "DL_Process",
     ["消毒", "CT值", "余氯", "水厂", "灭活"]),
    ("FC_DL_WeldHeatInputEnergy", "DL_Process",
     ["焊接", "线能量", "热输入", "熔深", "焊缝"]),
    ("FC_DL_BallMillCirculatingLoad", "DL_Process",
     ["磨矿", "返砂比", "分级", "球磨机", "选矿"]),
    ("FC_DL_IncineratorGrateHeatLoad", "DL_Process",
     ["焚烧炉", "炉排", "热负荷", "垃圾", "余热"]),
    ("FC_DL_TransformerLossLife", "DL_Process",
     ["变压器", "负载率", "寿命损失", "温升", "绝缘"]),
    ("FC_DL_StockyardPileCapacity", "DL_Process",
     ["堆场", "堆存量", "堆取料机", "散货", "港口"]),
    ("FC_DL_RubberCurePlateauTime", "DL_Process",
     ["橡胶", "硫化", "平坦期", "焦烧", "轮胎"]),
    ("FC_DL_InjectionClampTonnage", "DL_Process",
     ["注塑", "锁模力", "型腔压力", "投影面积", "模具"]),
    ("FC_DL_PaperMachineSteamDemand", "DL_Process",
     ["纸机", "蒸汽", "干燥部", "水分", "造纸"]),
    ("FC_DL_CementKilnCoalFeed", "DL_Process",
     ["回转窑", "煤粉", "喂煤量", "烧成带", "水泥"]),
    ("FC_DL_FoundrySandMulling", "DL_Process",
     ["铸造", "型砂", "混砂", "紧实率", "黏结剂"]),
    # ---- D AUTHOR 候选（6 取 6，备 8）----
    ("FC_DL_CtrlGainScheduleBlend", "DL_Control",
     ["增益调度", "分段插值", "权重", "调度表", "变参数"]),
    ("FC_DL_CtrlDerivativeNoiseGain", "DL_Control",
     ["微分项", "噪声放大", "滤波时间", "微分先行", "PID"]),
    ("FC_DL_HeapSiftCost", "DL_DataStruct",
     ["二叉堆", "堆化", "下沉", "比较次数", "优先队列"]),
    ("FC_DL_BatchCycleTimeCapacity", "DL_Batch",
     ["批次", "周期时间", "产能", "换批", "批处理"]),
    ("FC_DL_WatchdogHeartbeatTier", "DL_Diag",
     ["看门狗", "心跳", "分级", "失效检测", "冗余"]),
    ("FC_DL_SafetyChainResponseTime", "DL_Safety",
     ["安全链", "响应时间", "停机", "检测", "联锁"]),
    ("FC_DL_ValveSeatLeakEstimate", "DL_Diag",
     ["阀座", "内漏", "泄漏量", "关断", "诊断"]),
    ("FC_DL_EncoderQuadratureDecode", "DL_Motion",
     ["编码器", "正交解码", "四倍频", "方向", "脉冲"]),
    ("FC_DL_BitmapSetCardinality", "DL_DataStruct",
     ["位图", "集合基数", "计数", "字操作", "位运算"]),
    ("FC_DL_SiloLevelStratify", "DL_Process",
     ["料仓", "料位", "分层", "安息角", "储量"]),
]


def main():
    specs = [dict(n=n, tags=t) for n, c, t in CAND]
    bad = GT.collide(specs)
    hit = set(n for n, h in bad)
    print("候选 %d ｜ 撞名 %d ｜ 零命中 %d" % (len(specs), len(bad), len(specs) - len(bad)))
    for nm, h in bad:
        print("  x %-44s %s" % (nm, " ; ".join(h)))
    print("\n[fine] 零命中清单：")
    for n, c, t in CAND:
        if n not in hit:
            print("  ok %-44s %s" % (n, c))
    return 0


if __name__ == "__main__":
    sys.exit(main())
