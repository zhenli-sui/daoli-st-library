# -*- coding: utf-8 -*-
"""R212 题名探针池 7：班3 收尾补足（12 件级）。"""
PR, DV, CT, CM, DG, MO, EL, AL, MD, BA = ("DL_Process", "DL_Device", "DL_Control", "DL_Comm",
                                          "DL_Diag", "DL_Motion", "DL_Electric", "DL_Algo",
                                          "DL_MathData", "DL_Base")
RAW = [
    ("FC_DL_ClampForceMargin", DV, ["注塑", "锁模力", "裕度"]),
    ("FC_DL_CycleTimeEfficiency", DV, ["节拍", "效率", "产线"]),
    ("FC_DL_ChangeoverTimePct", DV, ["换型", "时间", "占比"]),
    ("FC_DL_OeeAvailabilityCalc", DV, ["OEE", "可用率", "设备"]),
    ("FC_DL_ScrapRateCalc", DV, ["废品率", "质量", "产线"]),
    ("FC_DL_BufferLevelTarget", DV, ["缓冲", "库存", "目标"]),
    ("FC_DL_TaktTimeBalance", DV, ["节拍", "平衡率", "工位"]),
    ("FC_DL_LabelApplyAccuracy", DV, ["贴标", "精度", "偏差"]),
    ("FC_DL_TorqueAuditMargin", MO, ["拧紧", "扭矩", "审计"]),
    ("FC_DL_WeldEnergyMonitor", EL, ["焊接", "能量", "监控"]),
    ("FC_DL_LeakTestCycleTime", DV, ["检漏", "节拍", "压力"]),
    ("FC_DL_VisionFalseReject", DV, ["视觉", "误判", "剔除"]),
    ("FC_DL_MotionBlurLimit", DV, ["视觉", "运动模糊", "曝光"]),
    ("FC_DL_LightIntensityNeed", DV, ["视觉", "照度", "光源"]),
    ("FC_DL_CameraFovCoverage", DV, ["视觉", "视场", "覆盖"]),
    ("FC_DL_CalibBoardTiltLimit", DV, ["标定", "倾斜", "板"]),
    ("FC_DL_EncoderSyncJitter", MO, ["编码器", "同步", "抖动"]),
    ("FC_DL_GripperForceLimit", MO, ["夹爪", "夹持力", "限值"]),
    ("FC_DL_PayloadInertiaRatio", MO, ["负载", "惯量比", "伺服"]),
    ("FC_DL_CableDragForceEst", MO, ["拖链", "阻力", "估算"]),
    ("FC_DL_AgvPathDeviation", MO, ["AGV", "路径", "偏差"]),
    ("FC_DL_BatterySwapTime", MO, ["换电", "时间", "AGV"]),
    ("FC_DL_WifiRoamGapMs", CM, ["漫游", "断链", "AGV"]),
    ("FC_DL_SafetyDistanceCalc", DV, ["安全距离", "光栅", "停止时间"]),
]
SPECS = [dict(n=n, cat=c, tags=t) for n, c, t in RAW]
TAGS = {n: t for n, c, t in RAW}
