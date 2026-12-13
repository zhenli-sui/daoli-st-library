# -*- coding: utf-8 -*-
"""R208 试点 3 件：验证 py→ST 自动翻译 + 闸门 + 双实现回代链路。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
from _r208_lib import S

ITEMS = [
    S("FC_DL_Dnp3UnsolicitedRetryBudget", "DL_Comm", ["dnp3", "重发", "预算", "链路"],
      "DNP3 主动上报重发预算：按单帧发送耗时与链路确认超时折算总占用时间|"
      "判据：预算 ≤ 链路超时 4 倍；超 6 倍需降上报频率或增大超时，防止通道被重发占满",
      "rFrameBytes:REAL:单帧字节数;rBaudBps:REAL:波特率 bit/s;rLinkTimeoutMs:REAL:链路确认超时 ms;"
      "rRetryMax:REAL:最大重发次数",
      "rFrameTxMs:REAL:单帧发送耗时 ms;rRetryBudgetMs:REAL:重发预算 ms;rBudgetRatio:REAL:预算倍率",
      ["rBitMs=1000.0/rBaudBps",
       ("rFrameTxMs=rFrameBytes*10.0*rBitMs", "按 10 bit/字节 估算帧发送时间"),
       "rRetryBudgetMs=rRetryMax*(rFrameTxMs+rLinkTimeoutMs)",
       "rBudgetRatio=rRetryBudgetMs/rLinkTimeoutMs"],
      "rRetryBudgetMs",
      "rRetryMax*rFrameBytes*10000.0/rBaudBps+rRetryMax*rLinkTimeoutMs",
      dict(rFrameBytes=64.0, rBaudBps=9600.0, rLinkTimeoutMs=200.0, rRetryMax=3.0),
      aux="单帧耗时 ms:rFrameBytes*10.0*1000.0/rBaudBps:5:200|预算倍率:1.0+3.0*(rFrameBytes*10000.0/rBaudBps)/200.0:1:9",
      pos="rBaudBps,rLinkTimeoutMs", nz="rFrameBytes,rRetryMax",
      g="rFrameBytes > 300.0:DNP3 单帧超过 300 字节，超长帧应分段"),

    S("FC_DL_RobustMadScale", "DL_MathData", ["稳健", "尺度", "四分位", "统计"],
      "稳健尺度估计：用四分位距折算等效标准差，抗离群点污染|"
      "判据：正态数据 sigma ≈ IQR/1.349；均值标准误 1.253·sigma/√n，用于判断样本量是否足够",
      "rQ1:REAL:下四分位;rQ3:REAL:上四分位;rSampleN:REAL:样本数",
      "rSigma:REAL:等效标准差;rMeanSe:REAL:均值标准误",
      ["rSigma=(rQ3-rQ1)/1.349",
       "rMeanSe=1.253*rSigma/SQRT(rSampleN)"],
      "rSigma",
      "(rQ3-rQ1)*(1.0/1.349)",
      dict(rQ1=10.0, rQ3=18.0, rSampleN=25.0),
      aux="均值标准误:1.253*((rQ3-rQ1)/1.349)/math.sqrt(rSampleN):1e-6:1e6",
      pos="rSampleN", g="rQ3 <= rQ1:上四分位必须大于下四分位"),

    S("FC_DL_ThermocoupleSimLagModel", "DL_Device", ["sim", "热电偶", "滞后", "模型"],
      "热电偶一阶滞后仿真模型：按时间常数与采样步长推进结点温度，输出新温度与稳态偏差|"
      "判据：步长/时间常数 ≤ 0.2 时显式一阶推进误差 <1%；超过 0.5 须减小步长防数值振荡",
      "rJunctionC:REAL:当前结点温度 C;rGasC:REAL:介质温度 C;rDtS:REAL:采样步长 s;rTauS:REAL:时间常数 s",
      "rAlpha:REAL:推进系数;rNextC:REAL:下一时刻温度 C;rLagRatio:REAL:步长时间常数比",
      ["rAlpha=1.0-math.exp(-rDtS/rTauS)",
       "rNextC=rJunctionC+(rGasC-rJunctionC)*rAlpha",
       "rLagRatio=rDtS/rTauS"],
      "rNextC",
      "rGasC+(rJunctionC-rGasC)*math.exp(-rDtS/rTauS)",
      dict(rJunctionC=20.0, rGasC=100.0, rDtS=1.0, rTauS=5.0),
      aux="推进系数:1.0-math.exp(-rDtS/rTauS):0:1|步长比:rDtS/rTauS:0:5",
      pos="rTauS", nz="rDtS", g="rDtS/rTauS > 0.5:步长超过时间常数一半，显式欧拉推进失真"),
]
