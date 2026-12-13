# -*- coding: utf-8 -*-
"""R212 b1：C2ST 台账 ready 项转译 6 件（origin=original-cport，语义映射来源逐件注明）。
台账 ready 22 条经三层闸 8 候选实测：7 零命中，本轮取 6 件（PidIntegralSeparation 因 L3 撞名剔除）。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
from _r208_lib import S
from _r212_bprobe import SPECS as BSPECS

PR, DV, CT, CM, DG, MO, EL, AL, MD, BA = ("DL_Process", "DL_Device", "DL_Control", "DL_Comm",
                                          "DL_Diag", "DL_Motion", "DL_Electric", "DL_Algo",
                                          "DL_MathData", "DL_Base")
_SRC = {
    "FC_DL_RingBufferOverwritePolicy": "QuantumLeaps/lock-free-ring-buffer（SPSC 无锁环形缓冲，MIT）",
    "FC_DL_HfsmTransitionMatrix": "andrew-gresyk/HFSM2（分层状态机转移表，MIT）",
    "FC_DL_EkfCovarianceUpdate": "dr-duplo/eekf（扩展卡尔曼协方差更新，MIT）",
    "FC_DL_TracIkJointLimit": "chenhaox/pytracik（TRAC-IK 逆解迭代，BSD-3）",
    "FC_DL_PackmlStateTimer": "ros-industrial/packml_ros2（PackML 状态机语义，Apache-2.0）",
    "FC_DL_BiquadCoeffFromFc": "igorinov/biquad（双二阶 IIR 系数设计，BSD-2）",
}
TAGS = {s["n"]: s["tags"] for s in BSPECS}

ITEMS = [
    S("FC_DL_RingBufferOverwritePolicy", BA, TAGS["FC_DL_RingBufferOverwritePolicy"],
      "单生产者单消费者环形缓冲的覆盖计数与填充率：未读数=写-读，溢出即覆盖|判据 未读数 ≤容量、丢包率 ≤1%",
      "rCapacity:REAL:缓冲容量（2 的幂）;rWriteCount:REAL:累计写入数;rReadCount:REAL:累计读出数;rMask:REAL:索引掩码",
      "rUnread:REAL:未读元素数;rOverwrites:REAL:被覆盖元素数;rFillPct:REAL:填充率 %;rLossPct:REAL:丢包率 %",
      [("rUnread=rWriteCount-rReadCount", "写减读"),
       ("rOverwrites=MAX(0.0,rWriteCount-rReadCount-rCapacity)", "超出容量的部分"),
       ("rFillPct=(rWriteCount-rReadCount)/rCapacity*100.0", "未读除容量"),
       ("rLossPct=MAX(0.0,rWriteCount-rReadCount-rCapacity)/rWriteCount*100.0", "覆盖数除写入数")],
      "rOverwrites", "MAX(0.0,rWriteCount-rReadCount-rCapacity)",
      "rCapacity=256.0;rWriteCount=1300.0;rReadCount=900.0;rMask=255.0",
      "rUnread:rWriteCount-rReadCount:0:2000|rLossPct:MAX(0.0,rWriteCount-rReadCount-rCapacity)/rWriteCount*100.0:0:100",
      pos="rCapacity,rWriteCount",
      nz="rReadCount,rMask",
      g="rReadCount > rWriteCount:读指针超过写指针，计数回绕或并发写坏，数据不可信"),

    S("FC_DL_HfsmTransitionMatrix", CT, TAGS["FC_DL_HfsmTransitionMatrix"],
      "分层状态机转移矩阵密度与跨层比例：矩阵格=状态数×事件数|判据 密度 10~60%；跨层转移 ≤20% 便于静态验证",
      "rStateCount:REAL:状态数;rEventCount:REAL:事件数;rTransitionCount:REAL:有效转移数;rCrossLevelCount:REAL:跨层转移数",
      "rMatrixCells:REAL:矩阵格数;rDensityPct:REAL:转移密度 %;rCrossPct:REAL:跨层占比 %;rPerState:REAL:每状态平均转移",
      [("rMatrixCells=rStateCount*rEventCount", "状态乘事件"),
       ("rDensityPct=rTransitionCount/(rStateCount*rEventCount)*100.0", "转移除格数"),
       ("rCrossPct=rCrossLevelCount/rTransitionCount*100.0", "跨层除转移"),
       ("rPerState=rTransitionCount/rStateCount", "转移除状态")],
      "rDensityPct", "rTransitionCount/(rStateCount*rEventCount)*100.0",
      "rStateCount=8.0;rEventCount=12.0;rTransitionCount=40.0;rCrossLevelCount=6.0",
      "rMatrixCells:rStateCount*rEventCount:1:20000|rCrossPct:rCrossLevelCount/rTransitionCount*100.0:0:100|rPerState:rTransitionCount/rStateCount:0.1:50",
      pos="rStateCount,rEventCount,rTransitionCount",
      nz="rCrossLevelCount",
      g="rTransitionCount > rStateCount*rEventCount:转移数超矩阵格数，转移表重复定义"),

    S("FC_DL_EkfCovarianceUpdate", AL, TAGS["FC_DL_EkfCovarianceUpdate"],
      "扩展卡尔曼协方差更新的迹与稳态值：tr(P⁺)=tr(P⁻)(1-K)+Q|判据 收敛比 <1 表示协方差收缩；稳态迹 ≥过程噪声",
      "rTraceP:REAL:更新前协方差迹;rGainTrace:REAL:增益迹;rProcessNoise:REAL:过程噪声 Q;rMeasDim:REAL:观测维数",
      "rTraceNew:REAL:更新后迹;rConvRatio:REAL:收敛比;rSteadyTrace:REAL:稳态迹估计",
      [("rTraceNew=rTraceP*(1.0-rGainTrace)+rProcessNoise", "旧迹乘剩余权重加噪声"),
       ("rConvRatio=(rTraceP*(1.0-rGainTrace)+rProcessNoise)/rTraceP", "新迹除旧迹"),
       ("rSteadyTrace=rProcessNoise/rGainTrace", "噪声除增益迹")],
      "rTraceNew", "rTraceP*(1.0-rGainTrace)+rProcessNoise",
      "rTraceP=2.0;rGainTrace=0.35;rProcessNoise=0.01;rMeasDim=2.0",
      "rConvRatio:(rTraceP*(1.0-rGainTrace)+rProcessNoise)/rTraceP:0:3|rSteadyTrace:rProcessNoise/rGainTrace:0.0001:10",
      pos="rTraceP,rGainTrace,rProcessNoise,rMeasDim",
      g="rGainTrace > 1.0:增益迹超 1，违反协方差增益定义，滤波器参数错"),

    S("FC_DL_TracIkJointLimit", MO, TAGS["FC_DL_TracIkJointLimit"],
      "迭代逆解的迭代占用率与关节限位裕度：迭代占用=迭代数÷上限|判据 占用 ≤70%、最紧关节裕度比 ≥0.2",
      "rJointCount:REAL:关节数;rAvgMarginDeg:REAL:平均限位裕度 °;rMinMarginDeg:REAL:最小裕度 °;rIterations:REAL:实际迭代数;rMaxIterations:REAL:迭代上限",
      "rIterPct:REAL:迭代占用率 %;rMarginRatio:REAL:最紧裕度与平均比;rIterLeft:REAL:剩余迭代数",
      [("rIterPct=rIterations/rMaxIterations*100.0", "迭代除上限"),
       ("rMarginRatio=rMinMarginDeg/rAvgMarginDeg", "最小除平均"),
       ("rIterLeft=rMaxIterations-rIterations", "上限减实际")],
      "rIterPct", "rIterations/rMaxIterations*100.0",
      "rJointCount=6.0;rAvgMarginDeg=20.0;rMinMarginDeg=5.0;rIterations=45.0;rMaxIterations=100.0",
      "rMarginRatio:rMinMarginDeg/rAvgMarginDeg:0:1.5|rIterLeft:rMaxIterations-rIterations:0:1000",
      pos="rJointCount,rAvgMarginDeg,rIterations,rMaxIterations",
      nz="rMinMarginDeg",
      g="rIterations > rMaxIterations:迭代数超上限仍未收敛，该位姿不可达或初值差"),

    S("FC_DL_PackmlStateTimer", CT, TAGS["FC_DL_PackmlStateTimer"],
      "PackML 状态机运行时间与可用率折损：可用=生产时间÷总状态时间|判据 可用率 ≥85%；待机与故障占比 ≤15%",
      "rStateDurationS:REAL:状态总时长 s;rIdleS:REAL:待机时长 s;rFaultS:REAL:故障时长 s",
      "rRunS:REAL:实际运行 s;rAvailPct:REAL:可用率 %;rLossPct:REAL:折损占比 %",
      [("rRunS=rStateDurationS-rIdleS-rFaultS", "总时长减待机与故障"),
       ("rAvailPct=(rStateDurationS-rIdleS-rFaultS)/rStateDurationS*100.0", "运行除总时长"),
       ("rLossPct=(rIdleS+rFaultS)/rStateDurationS*100.0", "待机加故障除总时长")],
      "rAvailPct", "(rStateDurationS-rIdleS-rFaultS)/rStateDurationS*100.0",
      "rStateDurationS=3600.0;rIdleS=300.0;rFaultS=200.0",
      "rRunS:rStateDurationS-rIdleS-rFaultS:0:200000|rLossPct:(rIdleS+rFaultS)/rStateDurationS*100.0:0:100",
      pos="rStateDurationS",
      nz="rIdleS,rFaultS",
      g="rIdleS+rFaultS >= rStateDurationS:停机时间占满统计窗，状态计时或状态映射有误"),

    S("FC_DL_BiquadCoeffFromFc", MD, TAGS["FC_DL_BiquadCoeffFromFc"],
      "双二阶低通按截止频率与 Q 设计系数：K=tan(πfc/fs)，按 a0 归一|判据 直流增益 0.95~1.05；a1/a2 落在稳定域",
      "rFcHz:REAL:截止频率 Hz;rFsHz:REAL:采样频率 Hz;rQ:REAL:品质因数",
      "rB0:REAL:b0 系数;rA1:REAL:a1 系数;rA2:REAL:a2 系数;rDcGain:REAL:直流增益",
      [("rB0=TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))", "K² 除归一化分母"),
       ("rA1=2.0*(TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)-1.0)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))", "二阶项系数"),
       ("rA2=(1.0-TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))", "常数项系数"),
       ("rDcGain=4.0*TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+2.0*(TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)-1.0)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))+(1.0-TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)))", "分子三项除分母三项")],
      "rB0", "TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))",
      "rFcHz=100.0;rFsHz=1000.0;rQ=0.707",
      "rA1:2.0*(TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)-1.0)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)):-3:1.5|rA2:(1.0-TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)):-1.5:1.5|rDcGain:4.0*TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+2.0*(TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz)-1.0)/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))+(1.0-TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))/(1.0+TAN(3.141592653589793*rFcHz/rFsHz)/rQ+TAN(3.141592653589793*rFcHz/rFsHz)*TAN(3.141592653589793*rFcHz/rFsHz))):0.9:1.1",
      pos="rFcHz,rFsHz,rQ",
      g="rFcHz*2.0 > rFsHz:截止频率超奈奎斯特一半，双线性变换失真，须提高采样率"),
]

for _it in ITEMS:
    _it["origin"] = "original-cport"
    _it["src"] = _SRC[_it["n"]]
    _it["deps"] = ("仅 IEC 61131-3 标准函数（ABS / TAN / MIN / MAX / SQRT）；"
                   "语义映射自 %s，按扫描周期安全形式重新表达" % _SRC[_it["n"]].split("（")[0])
