# -*- coding: utf-8 -*-
"""R212 s6：能源与公用工程 10 件（D 路 AUTHOR，末段补足班次件数）。数值全部脚本回代。"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
from _r208_lib import S
from _r212_pool5 import TAGS

PR, DV, CT, CM, DG, MO, EL, AL, MD, BA = ("DL_Process", "DL_Device", "DL_Control", "DL_Comm",
                                          "DL_Diag", "DL_Motion", "DL_Electric", "DL_Algo",
                                          "DL_MathData", "DL_Base")
ITEMS = [
    S("FC_DL_BlowdownHeatLoss", PR, TAGS["FC_DL_BlowdownHeatLoss"],
      "锅炉排污率与排污热损失：排污率=给水含盐÷(限值-给水含盐)|判据 ≤10%；超限须加强水处理",
      "rSteamKgH:REAL:产汽量 kg/h;rTdsFeed:REAL:给水含盐量 mg/L;rTdsLimit:REAL:炉水限值 mg/L;rEnthalpyRatioPct:REAL:排污焓差占比 %",
      "rBlowdownPct:REAL:排污率 %;rBlowdownKgH:REAL:排污量 kg/h;rHeatLossPct:REAL:排污热损失 %",
      [("rBlowdownPct=rTdsFeed/(rTdsLimit-rTdsFeed)*100.0", "含盐比折百分"),
       ("rBlowdownKgH=rSteamKgH*rTdsFeed/(rTdsLimit-rTdsFeed)", "产汽乘排污率"),
       ("rHeatLossPct=rTdsFeed/(rTdsLimit-rTdsFeed)*100.0*(rEnthalpyRatioPct/100.0)", "排污率乘焓差比")],
      "rBlowdownPct", "rTdsFeed/(rTdsLimit-rTdsFeed)*100.0",
      "rSteamKgH=10000.0;rTdsFeed=300.0;rTdsLimit=3000.0;rEnthalpyRatioPct=20.0",
      "rBlowdownKgH:rSteamKgH*rTdsFeed/(rTdsLimit-rTdsFeed):0:100000"
      "|rHeatLossPct:rTdsFeed/(rTdsLimit-rTdsFeed)*100.0*(rEnthalpyRatioPct/100.0):0:20",
      pos="rSteamKgH,rTdsLimit,rEnthalpyRatioPct",
      nz="rTdsFeed",
      g="rBlowdownPct > 10.0:排污率超 10%，热损失与补水成本偏高，须加强给水处理或回收排污热"),

    S("FC_DL_ExcessAirRatio", PR, TAGS["FC_DL_ExcessAirRatio"],
      "过量空气系数与最佳值偏差：α=21÷(21-O2)|判据 偏差 ≤5%；偏离排烟热损增大",
      "rO2Pct:REAL:烟气含氧量 %;rO2RefPct:REAL:最佳含氧量 %",
      "rAlpha:REAL:过量空气系数;rAlphaRef:REAL:最佳系数;rDevPct:REAL:相对最佳偏差 %",
      [("rAlpha=21.0/(21.0-rO2Pct)", "二十一除差值"),
       ("rAlphaRef=21.0/(21.0-rO2RefPct)", "按最佳含氧量折算"),
       ("rDevPct=ABS(21.0/(21.0-rO2Pct)-21.0/(21.0-rO2RefPct))/(21.0/(21.0-rO2RefPct))*100.0", "偏差除最佳")],
      "rAlpha", "21.0/(21.0-rO2Pct)",
      "rO2Pct=4.5;rO2RefPct=3.0",
      "rAlphaRef:21.0/(21.0-rO2RefPct):1:2|rDevPct:ABS(21.0/(21.0-rO2Pct)-21.0/(21.0-rO2RefPct))/(21.0/(21.0-rO2RefPct))*100.0:0:50",
      pos="rO2Pct,rO2RefPct",
      g="rO2Pct >= 21.0:含氧量达空气水平，说明未燃烧或测点失真，须校验氧量计;rDevPct > 5.0:过量空气偏离最佳超 5%，排烟热损增大，须调整风门"),

    S("FC_DL_CombustionEfficiency", PR, TAGS["FC_DL_CombustionEfficiency"],
      "按西格特公式折算排烟热损与燃烧效率：qA=(Tg-Ta)(0.66÷(21-O2)+0.009)|判据 效率 ≥90%",
      "rFlueTempC:REAL:排烟温度 ℃;rAmbientC:REAL:基准空气温度 ℃;rO2Pct:REAL:烟气含氧量 %",
      "rFlueLossPct:REAL:排烟热损失 %;rEffPct:REAL:燃烧效率 %;rRecoverablePct:REAL:可回收余热占效率点数 %",
      [("rFlueLossPct=(rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009)", "温差乘含氧修正"),
       ("rEffPct=100.0-(rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009)", "一百减热损"),
       ("rRecoverablePct=(rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009)*0.5", "热损中可回收一半")],
      "rEffPct", "100.0-(rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009)",
      "rFlueTempC=180.0;rAmbientC=25.0;rO2Pct=4.5",
      "rFlueLossPct:(rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009):0:30"
      "|rRecoverablePct:(rFlueTempC-rAmbientC)*(0.66/(21.0-rO2Pct)+0.009)*0.5:0:20",
      pos="rFlueTempC,rO2Pct",
      nz="rAmbientC",
      g="rO2Pct >= 21.0:含氧量异常，无法按西格特公式折算，须检查氧量计"),

    S("FC_DL_HeatRecoveryPct", PR, TAGS["FC_DL_HeatRecoveryPct"],
      "余热回收率与用热覆盖：回收率=已回收÷可回收|判据 ≥20%；过低说明换热面积或旁通有问题",
      "rExhaustKw:REAL:排烟可回收热 kW;rRecoveredKw:REAL:实际回收 kW;rDemandKw:REAL:用热需求 kW",
      "rRecoverPct:REAL:回收率 %;rCoverPct:REAL:需求覆盖率 %;rUnusedKw:REAL:回收未用 kW",
      [("rRecoverPct=rRecoveredKw/rExhaustKw*100.0", "回收除可回收"),
       ("rCoverPct=rRecoveredKw/rDemandKw*100.0", "回收除需求"),
       ("rUnusedKw=rRecoveredKw-rDemandKw", "回收减需求")],
      "rRecoverPct", "rRecoveredKw/rExhaustKw*100.0",
      "rExhaustKw=1200.0;rRecoveredKw=420.0;rDemandKw=350.0",
      "rCoverPct:rRecoveredKw/rDemandKw*100.0:0:200|rUnusedKw:rRecoveredKw-rDemandKw:-10000:10000",
      pos="rExhaustKw,rRecoveredKw,rDemandKw",
      g="rRecoverPct < 20.0:余热回收率低于 20%，排烟带走大量可用热，须复核换热面积与旁通阀位"),

    S("FC_DL_AirReceiverCapacity", PR, TAGS["FC_DL_AirReceiverCapacity"],
      "储气罐有效容积与缓冲时间：有效容积=V(p1-p2)/p_atm|判据 缓冲 ≥30 s",
      "rReceiverL:REAL:储气罐容积 L;rDemandNm3Min:REAL:用气量 Nm3/min;rPressBar:REAL:工作压力 bar;"
      "rMinPressBar:REAL:最低允许压力 bar;rAtmBar:REAL:大气压 bar",
      "rUsableM3:REAL:有效调节容积 m3;rBufferS:REAL:缓冲时间 s;rBufferMin:REAL:缓冲时间 min",
      [("rUsableM3=rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar", "容积乘压差除大气压"),
       ("rBufferS=rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar/rDemandNm3Min*60.0", "有效容积除用气折秒"),
       ("rBufferMin=rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar/rDemandNm3Min", "有效容积除用气")],
      "rBufferS", "rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar/rDemandNm3Min*60.0",
      "rReceiverL=2000.0;rDemandNm3Min=6.0;rPressBar=7.0;rMinPressBar=5.5;rAtmBar=1.0",
      "rUsableM3:rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar:0:1000"
      "|rBufferMin:rReceiverL/1000.0*(rPressBar-rMinPressBar)/rAtmBar/rDemandNm3Min:0:100",
      pos="rReceiverL,rDemandNm3Min,rPressBar,rAtmBar",
      nz="rMinPressBar",
      g="rMinPressBar >= rPressBar:最低压力不低于工作压力，储气罐无有效调节容积，须重设压力带"),

    S("FC_DL_FanStaticPressure", PR, TAGS["FC_DL_FanStaticPressure"],
      "风机全压与系统阻力余量：系统阻力=管道+滤网+风阀|判据 余量 ≥0；不足风量不达标",
      "rFanPa:REAL:风机全压 Pa;rDuctPa:REAL:管道阻力 Pa;rFilterPa:REAL:滤网阻力 Pa;rDamperPa:REAL:风阀阻力 Pa",
      "rSystemPa:REAL:系统总阻力 Pa;rMarginPa:REAL:全压余量 Pa;rMarginPct:REAL:余量占全压 %",
      [("rSystemPa=rDuctPa+rFilterPa+rDamperPa", "各项阻力求和"),
       ("rMarginPa=rFanPa-(rDuctPa+rFilterPa+rDamperPa)", "全压减系统阻力"),
       ("rMarginPct=(rFanPa-(rDuctPa+rFilterPa+rDamperPa))/rFanPa*100.0", "余量除全压")],
      "rMarginPa", "rFanPa-rDuctPa-rFilterPa-rDamperPa",
      "rFanPa=1200.0;rDuctPa=780.0;rFilterPa=250.0;rDamperPa=80.0",
      "rSystemPa:rDuctPa+rFilterPa+rDamperPa:0:10000|rMarginPct:(rFanPa-(rDuctPa+rFilterPa+rDamperPa))/rFanPa*100.0:-100:100",
      pos="rFanPa,rDuctPa,rFilterPa,rDamperPa",
      g="rMarginPa < 0.0:系统阻力超风机全压，风量不足，须清洗滤网或更换高全压风机"),

    S("FC_DL_ValveAuthorityRatio", CT, TAGS["FC_DL_ValveAuthorityRatio"],
      "调节阀权度与增益变化倍数：权度=阀压降÷(阀+系统压降)|判据 ≥0.3；不足增益剧烈变化",
      "rValveDropKpa:REAL:阀门全开压降 kPa;rSystemDropKpa:REAL:系统其余压降 kPa",
      "rAuthority:REAL:阀门权度;rValveSharePct:REAL:阀压降占比 %;rGainSwingRatio:REAL:增益变化倍数",
      [("rAuthority=rValveDropKpa/(rValveDropKpa+rSystemDropKpa)", "阀压降除总压降"),
       ("rValveSharePct=rValveDropKpa/(rValveDropKpa+rSystemDropKpa)*100.0", "权度折百分"),
       ("rGainSwingRatio=1.0/(rValveDropKpa/(rValveDropKpa+rSystemDropKpa))", "权度取倒数")],
      "rAuthority", "rValveDropKpa/(rValveDropKpa+rSystemDropKpa)",
      "rValveDropKpa=60.0;rSystemDropKpa=180.0",
      "rValveSharePct:rValveDropKpa/(rValveDropKpa+rSystemDropKpa)*100.0:0:100"
      "|rGainSwingRatio:1.0/(rValveDropKpa/(rValveDropKpa+rSystemDropKpa)):0:100",
      pos="rValveDropKpa,rSystemDropKpa",
      g="rAuthority < 0.3:阀门权度不足 0.3，低开度增益剧烈变化，须增大阀压降或改小口径"),

    S("FC_DL_TankTurnoverRate", PR, TAGS["FC_DL_TankTurnoverRate"],
      "储罐日周转次数与物料停留时间：周转=日处理量÷容积|判据 周转 ≥0.2 次/天",
      "rTankM3:REAL:储罐容积 m3;rThroughputM3H:REAL:处理流量 m3/h",
      "rTurnoverPerDay:REAL:日周转次数;rResidenceH:REAL:停留时间 h;rResidenceDay:REAL:停留时间 天",
      [("rTurnoverPerDay=rThroughputM3H*24.0/rTankM3", "日处理量除容积"),
       ("rResidenceH=rTankM3/rThroughputM3H", "容积除流量"),
       ("rResidenceDay=rTankM3/rThroughputM3H/24.0", "容积除流量折天")],
      "rResidenceH", "rTankM3/rThroughputM3H",
      "rTankM3=200.0;rThroughputM3H=15.0",
      "rTurnoverPerDay:rThroughputM3H*24.0/rTankM3:0:100|rResidenceDay:rTankM3/rThroughputM3H/24.0:0:100",
      pos="rTankM3,rThroughputM3H",
      g="rTurnoverPerDay < 0.2:日周转不足 0.2 次，停留过久会分层或变质，须降液位运行或减容"),

    S("FC_DL_ReactorHeatRemovalMargin", PR, TAGS["FC_DL_ReactorHeatRemovalMargin"],
      "反应器移热裕度与冷却水流量：裕度=(能力-放热)÷放热|判据 ≥20%；不足有飞温风险",
      "rHeatGenKw:REAL:反应放热 kW;rCoolCapKw:REAL:移热能力 kW;rCoolInC:REAL:冷却水进口 ℃;"
      "rCoolOutC:REAL:冷却水出口 ℃;rCpKjKgK:REAL:比热 kJ/(kg·K)",
      "rMarginKw:REAL:移热裕度 kW;rMarginPct:REAL:裕度占比 %;rCoolFlowKgS:REAL:需冷却水流量 kg/s",
      [("rMarginKw=rCoolCapKw-rHeatGenKw", "能力减放热"),
       ("rMarginPct=(rCoolCapKw-rHeatGenKw)/rHeatGenKw*100.0", "裕度除放热"),
       ("rCoolFlowKgS=rCoolCapKw/(rCpKjKgK*(rCoolOutC-rCoolInC))", "能力除比热温差")],
      "rMarginPct", "(rCoolCapKw-rHeatGenKw)/rHeatGenKw*100.0",
      "rHeatGenKw=850.0;rCoolCapKw=1100.0;rCoolInC=30.0;rCoolOutC=38.0;rCpKjKgK=4.18",
      "rMarginKw:rCoolCapKw-rHeatGenKw:-10000:10000"
      "|rCoolFlowKgS:rCoolCapKw/(rCpKjKgK*(rCoolOutC-rCoolInC)):0:1000",
      pos="rHeatGenKw,rCoolCapKw,rCpKjKgK",
      nz="rCoolOutC",
      g="rCoolOutC <= rCoolInC:冷却水温升非正，换热器无有效传热，须查冷却水侧流量;"
        "rMarginPct < 20.0:移热裕度不足 20%，放热波动有飞温风险，须提高冷却能力或降负荷"),

    S("FC_DL_AerationDemandKw", PR, TAGS["FC_DL_AerationDemandKw"],
      "曝气需氧量与鼓风机功率：需氧=流量×BOD 去除×氧当量|判据 单耗 ≤0.3 kWh/m3",
      "rFlowM3D:REAL:处理水量 m3/d;rBodInMgL:REAL:进水 BOD mg/L;rBodOutMgL:REAL:出水 BOD mg/L;"
      "rO2PerKgBod:REAL:氧当量 kgO2/kgBOD;rBlowerKwhPerKg:REAL:鼓风单耗 kWh/kgO2",
      "rO2KgD:REAL:日需氧量 kg/d;rPowerKw:REAL:鼓风机功率 kW;rKwhPerM3:REAL:单位水量电耗 kWh/m3",
      [("rO2KgD=rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0", "水量乘去除浓度乘氧当量"),
       ("rPowerKw=rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0*rBlowerKwhPerKg/24.0", "需氧乘单耗折功率"),
       ("rKwhPerM3=(rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0*rBlowerKwhPerKg/24.0)/(rFlowM3D/24.0)", "功率除时均水量")],
      "rPowerKw", "rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0*rBlowerKwhPerKg/24.0",
      "rFlowM3D=20000.0;rBodInMgL=250.0;rBodOutMgL=20.0;rO2PerKgBod=1.1;rBlowerKwhPerKg=0.6",
      "rO2KgD:rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0:0:1000000"
      "|rKwhPerM3:(rFlowM3D*(rBodInMgL-rBodOutMgL)*rO2PerKgBod/1000.0*rBlowerKwhPerKg/24.0)/(rFlowM3D/24.0):0:5",
      pos="rFlowM3D,rBodInMgL,rO2PerKgBod,rBlowerKwhPerKg",
      nz="rBodOutMgL",
      g="rBodInMgL <= rBodOutMgL:进水浓度不高于出水，负荷计算无意义，须核对化验数据"),
]

for _it in ITEMS:
    _it["origin"] = "original-author"
