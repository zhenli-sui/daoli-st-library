# -*- coding: utf-8 -*-
"""R208 班2 候选池：B4 规约细节 / B5 健康运维 / B8 仿真 / B2 数值 / B3 控制 / B7 行业。"""
RAW = """
Iec104KAckWindow|104,确认,窗口,电力
Iec104TBitsResend|104,t位,重发,电力
Iec104AsduCauseLen|104,asdu,原因,长度
Dnp3ObjGroupLen|dnp3,对象组,长度,电力
ModbusRtuCharTimeout|modbus,字符,超时,串口
ModbusCrcByteOrderCheck|modbus,crc,字节序,校验
BacnetObjectListSeg|bacnet,对象列表,分段,楼宇
MqttSessionExpiryS|mqtt,会话,过期,物联网
UdpKeepaliveProbeGap|udp,保活,探测,间隔
SerialParityOverhead|serial,校验位,开销,串口
FramePreambleSearchSpan|frame,前导,搜索,窗口
Can_SamplePointCheck|can_,采样点,校验,车辆
ValvePositionerHealthHunting|health,定位器,振荡
MotorHealthBearingTempRise|health,电机,轴承,温升
PumpHealthSealTempRise|health,泵,密封,温升
TransformerHealthFanBank|health,变压器,冷却器,风机
AlarmRationalizationRatio|alarm,合理化,比例
MaintenanceBacklogDays|maint,积压,天数
CompressorHealthOilUse|health,压缩机,油耗
BearingFaultHighFreqEnergy|fault,轴承,高频,能量
SensorHealthStuckDetect|health,传感器,卡滞,检测
CableHealthThermalTrend|cable,热趋势,健康,电缆
ValveSimPositionerGainModel|sim,阀门,定位器,增益
PumpSimParallelHeadModel|sim,泵,并联,扬程
FurnaceSimZoneBalanceModel|sim,炉,分区,热平衡
TankSimOverflowModel|sim,储罐,溢流,模型
PipeSimFrictionHeadModel|sim,管道,沿程,阻力
MotorSimInrushModel|sim,电机,启动电流,模型
FanSimParallelModel|sim,风机,并联,模型
ConveyorSimStartTorqueModel|sim,输送机,启动转矩
MedianOfThreeEstimate|中位数,三点,估计
WeightedLeastSquaresResidual|加权,最小二乘,残差
CubicHermiteTangent|hermite,切线,插值
SimpsonCompositeError|simpson,复合,误差
HurstExponentEstimate|hurst,长程,相关
EntropyHistogramNorm|熵,直方图,归一
CrossCorrelationPeakLag|cross,互相关,滞后
RobustScaleTrimmedRange|稳健,截尾,极差
FeedforwardDeadTimeLead|前馈,纯滞后,超前
SplitRangeOverlapPct|分程,重叠,百分比
CascadeRatioBumpless|串级,无扰,切换
ServoAccelFeedforward|伺服,加速度前馈
LoopScanRatioCheck|回路,扫描比,校验
StepperMicrostepError|步进,细分,误差
PaperStockRefinerLoad|造纸,打浆,负荷
BrewKettleEvaporationRate|发酵,煮沸,蒸发
PharmaTabletCompressionForce|制药,压片,压力
WaterCoagulantDose|水处理,混凝,加药
HvacEconomizerDamperPct|空调,经济器,风门
WindTurbineCapacityFactor|风电,容量系数
"""

SPECS = []
for ln in RAW.strip().splitlines():
    ln = ln.strip()
    if not ln:
        continue
    nm, tg = ln.split("|")
    SPECS.append(dict(n="FC_DL_" + nm, tags=[t for t in tg.split(",") if t]))
