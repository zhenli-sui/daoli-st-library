# -*- coding: utf-8 -*-
"""R174 协议族 / 诊断子域 覆盖扫描（只在 0 命中处开题）"""
import json, io, re

REG = r"C:\Library\INDEX_REGISTRY.json"
d = json.load(io.open(REG, encoding="utf-8"))
comps = d["components"]
blob = [(c["name"] + " " + " ".join(str(t) for t in (c.get("function_tags") or []))).lower()
        for c in comps]
names = [c["name"].lower() for c in comps]

PROTO = """ethercat gige sercos iii powerlink profinet profibus p-net modbus rtu modbus tcp
dnp3 iec60870 iec61850 goose sv mms c37.118 iec103 60870-5-101
canopen canopen fd j1939 iso11783 nmea2000 obd uds xcp ccp gmlan flexray lin
bacnet knx lonworks m-bus mbus metering mb-iec dlms cosem iec62056
hart hart-ip foundation profibus-pa
opcua opc-ua pubsub tsn 802.1qbv 802.1as ptp gptp
mqtt amqp coap lwm2m http rest soap xml json
zigbee z-wave thread matter bluetooth ble lora lorawan nb-iot sigfox wmbus
s7comm s7plus fins hostlink mc cclink cc-link melsec slmp ethernetip enip cip
devicenet controlnet interbus as-i asi modbus-plus
bacnet mstp apdu bvlc
ocpp openadr sep2 ieee2030.5 sunspec
io-link sercos varan mechatrolink ethercat-foe
modbus ascii rtu-over-tcp
profisafe cip-safety failsafe
sparkplug nmea j1587 j1708 arinc429 arinc 1553 mil-std
hart 4-20ma hart7
iec 61131 twincat ads ams
ethernet powlink codesys
""".split()

print("=== 协议族命中 ===")
zero_p = []
for k in PROTO:
    n = sum(1 for b in blob if k in b)
    if n == 0:
        zero_p.append(k)
print("0 命中 %d/%d:" % (len(zero_p), len(PROTO)))
print(" ".join(zero_p))

DIAG = """剩余寿命 rul 维纳过程 wiener 伽马过程 gamma
威布尔 weibull 对数正态 lognormal 比例风险 cox
卡尔曼 kalman 粒子滤波 particle 状态观测 observer
残差生成 residual 阈值自适应 adaptive-threshold cusum
主元分析 pca 偏最小二乘 pls 独立成分 ica
包络谱 envelope 倒谱 cepstrum 边带 sideband 调制 demod
阶次分析 order 扭振 torsional 齿轮啮合 gear-mesh
气阀 valve 活塞 piston 缸压 cylinder-pressure 失火 misfire
油液 oil 铁谱 ferrography 磨粒 wear-debris 粘度 viscosity 水分
红外 infrared 热像 thermography 温差 热点
超声 ultrasonic 声发射 acoustic-emission 泄漏 leak
局部放电 partial-discharge 介损 tan-delta 绕组 winding
接地 grounding 绝缘 insulation 极化指数 pi 吸收比
蓄电池 battery 内阻 internal-resistance 容量 落后 单体
备件 spare 库存 安全库存 reorder eoq 周转
校准 calibration 漂移 drift 不确定度 uncertainty 溯源 traceab
mttr mtbf 可用度 availability 可靠度 reliability 失效率
fmea fmeca rcm 维修策略 预防 maintenance-strategy
报警管理 alarm 泛滥 flood 抑制 suppress 搁置 shelve 死区
首出 first-out 顺序 sequence-of-events soe
安全仪表 sil sis 联锁 interlock 旁路 bypass 批复
""".split()

print("\n=== 诊断/维护子域命中 ===")
zero_d = []
for k in DIAG:
    n = sum(1 for b in blob if k in b)
    if n == 0:
        zero_d.append(k)
print("0 命中 %d/%d:" % (len(zero_d), len(DIAG)))
print(" ".join(zero_d))
