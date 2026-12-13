# -*- coding: utf-8 -*-
"""R191 D 段：AUTHOR 主创 6 件（origin=original-author）。
控制（纯滞后 Padé 相位误差）/ 数学（差压开方迁移、ADC ENOB）/
功能安全（1oo1 含 CCF 的 PFDavg）/ 设备（蓄能器保压时间）/ 批处理（夹套冷却水量）。
ST 体与 py 闭式同构；验收向量由 emit 的 py 侧独立回代，禁手写。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- s01 纯滞后 Padé 近似的相位误差判据
FM.FAMS["s01"] = dict(
    ins=[('rW', 'REAL', '考察角频率 rad/s'), ('rL', 'REAL', '纯滞后时间 s'), ('rErrMax', 'REAL', '允许相位误差 °')],
    outs=[('rTruePh', 'REAL', '真实滞后相角 °'), ('rPadePh', 'REAL', '一阶 Padé 相角 °'),
          ('rErr', 'REAL', '误差 °'), ('bOk', 'BOOL', '近似是否可用')],
    locs=[],
    body="""
    rTruePh := 0.0;                              // 真实相角清零
    rPadePh := 0.0;                              // Padé 相角清零
    rErr := 0.0;                                 // 误差清零
    bOk := FALSE;                                // 默认不可用
    IF rW <= 0.0 THEN                            // 角频率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rL <= 0.0 THEN                            // 滞后时间非正
        RETURN;                                  // 参数非法
    END_IF;
    rTruePh := rW * rL * 57.29577951;            // 真实滞后相角 ωL 弧度转度
    rPadePh := 2.0 * ATAN(rW * rL / 2.0) * 57.29577951;  // 一阶 Padé 相角
    rErr := rTruePh - rPadePh;                   // 近似误差，Padé 恒偏小
    IF rErr <= rErrMax THEN                      // 误差在允许范围内
        bOk := TRUE;                             // 近似可用
    END_IF;
    {F} := rErr;                                 // 返回相位误差
""",
    py="0.0 if (rW<=0.0 or rL<=0.0) else rW*rL*57.29577951-2.0*math.atan(rW*rL/2.0)*57.29577951",
    ret="REAL",
)

# ---- s02 差压变送器开方 + 量程迁移
FM.FAMS["s02"] = dict(
    ins=[('rI', 'REAL', '输出电流 mA'), ('rSpan', 'REAL', '量程 kPa'), ('rShift', 'REAL', '迁移量 kPa（负迁移为负）')],
    outs=[('rDp', 'REAL', '实际差压 kPa'), ('rFlow', 'REAL', '流量百分量 %'), ('bOk', 'BOOL', '是否在量程内')],
    locs=[],
    body="""
    rDp := 0.0;                                  // 差压清零
    rFlow := 0.0;                                // 流量清零
    bOk := FALSE;                                // 默认越界
    IF rSpan <= 0.0 THEN                         // 量程非正
        RETURN;                                  // 参数非法
    END_IF;
    rDp := (rI - 4.0) / 16.0 * rSpan + rShift;   // 4~20mA 线性化后叠加迁移量
    IF rDp < 0.0 THEN                            // 迁移过量成负差压
        RETURN;                                  // 开方无意义
    END_IF;
    IF rDp > rSpan THEN                          // 超出量程上限
        RETURN;                                  // 参数越界
    END_IF;
    rFlow := SQRT(rDp / rSpan) * 100.0;          // 差压开方得流量百分量
    bOk := TRUE;                                 // 在量程内
    {F} := rFlow;                                // 返回流量百分量
""",
    py="0.0 if (rSpan<=0.0) else (0.0 if ((rI-4.0)/16.0*rSpan+rShift)<0.0 or ((rI-4.0)/16.0*rSpan+rShift)>rSpan else math.sqrt(((rI-4.0)/16.0*rSpan+rShift)/rSpan)*100.0)",
    ret="REAL",
)

# ---- s03 联锁旁路对 SIF 平均失效概率的影响
FM.FAMS["s03"] = dict(
    ins=[('rLdu', 'REAL', '未检出危险失效率 1/h'), ('rTI', 'REAL', '检验测试间隔 h'),
         ('rTbypass', 'REAL', '旁路累计时间 h'), ('rTperiod', 'REAL', '统计周期 h'), ('rPfdMax', 'REAL', 'PFDavg 上限')],
    outs=[('rPfdNom', 'REAL', '未旁路时 PFDavg'), ('rFbypass', 'REAL', '旁路时间占比'),
          ('rPfdTot', 'REAL', '计入旁路后 PFDavg'), ('bOk', 'BOOL', '是否仍满足目标')],
    locs=[],
    body="""
    rPfdNom := 0.0;                              // 名义 PFD 清零
    rFbypass := 0.0;                             // 旁路占比清零
    rPfdTot := 0.0;                              // 合计 PFD 清零
    bOk := FALSE;                                // 默认不满足
    IF rLdu <= 0.0 THEN                          // 失效率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTI <= 0.0 THEN                           // 测试间隔非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTbypass < 0.0 THEN                       // 旁路时间为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rTperiod <= 0.0 OR rTbypass >= rTperiod THEN  // 周期或旁路越界
        RETURN;                                  // 参数非法
    END_IF;
    rPfdNom := rLdu * rTI / 2.0;                 // 1oo1 三角分布均值
    rFbypass := rTbypass / rTperiod;             // 旁路时间占比
    rPfdTot := rPfdNom * (1.0 - rFbypass) + rFbypass;  // 旁路期间 SIF 视为完全失效（PFD=1）
    IF rPfdTot <= rPfdMax THEN                   // 仍低于目标上限
        bOk := TRUE;                             // 满足
    END_IF;
    {F} := rPfdTot;                              // 返回计入旁路的 PFDavg
""",
    py="0.0 if (rLdu<=0.0 or rTI<=0.0 or rTbypass<0.0 or rTperiod<=0.0 or rTbypass>=rTperiod) else rLdu*rTI/2.0*(1.0-rTbypass/rTperiod)+rTbypass/rTperiod",
    ret="REAL",
)

# ---- s04 蓄能器保压时间与有效油量
FM.FAMS["s04"] = dict(
    ins=[('rV0', 'REAL', '蓄能器容积 L'), ('rQleak', 'REAL', '泄漏流量 L/min'),
         ('rP1', 'REAL', '起始压力 MPa'), ('rP2', 'REAL', '允许最低压力 MPa'), ('rN', 'REAL', '多变指数')],
    outs=[('rT', 'REAL', '保压时间 min'), ('rUsable', 'REAL', '有效排油量 L'), ('bOk', 'BOOL', '压差是否合理')],
    locs=[],
    body="""
    rT := 0.0;                                   // 保压时间清零
    rUsable := 0.0;                              // 有效油量清零
    bOk := FALSE;                                // 默认不合理
    IF rV0 <= 0.0 THEN                           // 容积非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rQleak <= 0.0 THEN                        // 泄漏流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP2 <= 0.0 OR rP1 <= rP2 THEN             // 压力关系不合理
        RETURN;                                  // 参数非法
    END_IF;
    IF rN <= 0.0 THEN                            // 多变指数非正
        RETURN;                                  // 参数非法
    END_IF;
    rT := rV0 / rQleak * (EXPT(rP1 / rP2, 1.0 / rN) - 1.0);  // 多变过程放气时间
    rUsable := rV0 * (1.0 - rP2 / rP1);          // 等温近似有效排油量
    bOk := TRUE;                                 // 合理
    {F} := rT;                                   // 返回保压时间
""",
    py="0.0 if (rV0<=0.0 or rQleak<=0.0 or rP2<=0.0 or rP1<=rP2 or rN<=0.0) else rV0/rQleak*((rP1/rP2)**(1.0/rN)-1.0)",
    ret="REAL",
)

# ---- s05 反应釜夹套冷却水量
FM.FAMS["s05"] = dict(
    ins=[('rM', 'REAL', '批量 kg'), ('rCp', 'REAL', '物料比热 kJ/kgK'), ('rDT', 'REAL', '需移除温降 K'),
         ('rT', 'REAL', '控温时长 s'), ('rCw', 'REAL', '冷却水比热 kJ/kgK'), ('rDTw', 'REAL', '冷却水温升 K')],
    outs=[('rQ', 'REAL', '平均移热功率 kW'), ('rW', 'REAL', '冷却水质量流量 kg/s'),
          ('rVol', 'REAL', '冷却水体积流量 m3/h'), ('bOk', 'BOOL', '数据是否有效')],
    locs=[],
    body="""
    rQ := 0.0;                                   // 移热功率清零
    rW := 0.0;                                   // 水流量清零
    rVol := 0.0;                                 // 体积流量清零
    bOk := FALSE;                                // 默认无效
    IF rM <= 0.0 THEN                            // 批量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCp <= 0.0 OR rDT <= 0.0 THEN             // 比热或温降非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT <= 0.0 THEN                            // 时长非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCw <= 0.0 OR rDTw <= 0.0 THEN            // 水侧参数非正
        RETURN;                                  // 参数非法
    END_IF;
    rQ := rM * rCp * rDT / rT;                   // kW = kg×kJ/kgK×K/s
    rW := rQ / (rCw * rDTw);                     // 水侧热平衡反解质量流量
    rVol := rW * 3600.0 / 1000.0;                // 水密度取 1 kg/L
    bOk := TRUE;                                 // 有效
    {F} := rVol;                                 // 返回体积流量
""",
    py="0.0 if (rM<=0.0 or rCp<=0.0 or rDT<=0.0 or rT<=0.0 or rCw<=0.0 or rDTw<=0.0) else rM*rCp*rDT/rT/(rCw*rDTw)*3600.0/1000.0",
    ret="REAL",
)

# ---- s06 ADC 有效位数 ENOB 与量化台阶
FM.FAMS["s06"] = dict(
    ins=[('rSinad', 'REAL', '信纳比 dB'), ('rFs', 'REAL', '满量程 V'), ('rEnobMin', 'REAL', '有效位数下限 bit')],
    outs=[('rEnob', 'REAL', '有效位数 bit'), ('rLsb', 'REAL', '量化台阶 uV'), ('bOk', 'BOOL', '是否满足下限')],
    locs=[],
    body="""
    rEnob := 0.0;                                // 有效位数清零
    rLsb := 0.0;                                 // 量化台阶清零
    bOk := FALSE;                                // 默认不满足
    IF rSinad <= 0.0 THEN                        // 信纳比非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rFs <= 0.0 THEN                           // 满量程非正
        RETURN;                                  // 参数非法
    END_IF;
    rEnob := (rSinad - 1.76) / 6.02;             // 理想 ADC 的 SNR=6.02N+1.76
    IF rEnob <= 0.0 THEN                         // 有效位数为负
        RETURN;                                  // 无有效分辨
    END_IF;
    rLsb := rFs / EXPT(2.0, rEnob) * 1000000.0;  // V→uV 折算量化台阶
    IF rEnob >= rEnobMin THEN                    // 达有效位数下限
        bOk := TRUE;                             // 满足
    END_IF;
    {F} := rEnob;                                // 返回有效位数
""",
    py="0.0 if (rSinad<=0.0 or rFs<=0.0 or (rSinad-1.76)/6.02<=0.0) else (rSinad-1.76)/6.02",
    ret="REAL",
)

ITEMS = [
    ("s01", "FC_DL_PadeDelayPhaseErrorCalc", "DL_Algo", "FUNCTION",
     "纯滞后环节一阶 Padé 近似的相位误差：真实相角 ωL 与 Padé 相角 2·atan(ωL/2) 之差恒为负偏差，"
     "在考察频率处误差超限即判该近似不可用于稳定性分析，避免用 Padé 替代 e^(−Ls) 后误判相位裕度。",
     ["控制", "纯滞后", "pade", "相位裕度", "delay", "stability"],
     dict(rW=1.0, rL=0.5, rErrMax=5.0)),
    ("s02", "FC_DL_DpTransmitterSqrtShiftCalc", "DL_MathData", "FUNCTION",
     "差压变送器开方输出与量程迁移解算：先把 4~20 mA 线性化并叠加迁移量得实际差压，再按 ΔP/Pspan 开方得流量百分量，"
     "负差压或超量程一律拒算，避免迁移设错导致开方后流量虚假偏高。",
     ["数学", "差压", "开方", "迁移", "transmitter", "flow"],
     dict(rI=12.0, rSpan=100.0, rShift=-20.0)),
    ("s03", "FC_DL_DiagSifBypassPfdImpactCalc", "DL_Diag", "FUNCTION",
     "联锁旁路对安全仪表功能平均失效概率的影响：未旁路时 PFDavg 取 λDU·TI/2，旁路期间 SIF 视为完全失效（PFD=1），"
     "按旁路时间占比加权得计入旁路后的 PFDavg，用于判断长期旁路是否已把 SIL 等级拉低一级。",
     ["诊断", "功能安全", "旁路时间", "联锁", "bypass", "impact"],
     dict(rLdu=0.000001, rTI=8760.0, rTbypass=24.0, rTperiod=8760.0, rPfdMax=0.01)),
    ("s04", "FC_DL_AccumulatorHoldTimeCalc", "DL_Device", "FUNCTION",
     "皮囊式蓄能器保压时间与有效排油量：按多变过程 P^(1/n) 关系由容积、泄漏流量与起止压力求保压时间，"
     "并按等温近似给出可排油量，用于停机保压与应急动作次数核算。",
     ["保压时间", "蓄能器", "泄漏排油", "accumulator", "holdtime", "discharge"],
     dict(rV0=10.0, rQleak=0.02, rP1=16.0, rP2=14.0, rN=1.4)),
    ("s05", "FC_DL_JacketCoolingWaterFlowCalc", "DL_Algo", "FUNCTION",
     "反应釜夹套冷却水量：由批量、物料比热、需移除温降与控温时长求平均移热功率，"
     "再按水侧热平衡反解冷却水质量流量并折算体积流量，用于批处理段降温配方与调节阀选型。",
     ["批处理", "夹套", "冷却水量", "传热平衡", "jacket", "flowrate"],
     dict(rM=2000.0, rCp=3.5, rDT=40.0, rT=3600.0, rCw=4.18, rDTw=8.0)),
    ("s06", "FC_DL_AdcEnobFromSinadCalc", "DL_MathData", "FUNCTION",
     "由信纳比反算 ADC 有效位数与量化台阶：按理想 ADC 的 SNR=6.02N+1.76 关系求 ENOB，"
     "再由满量程与 2^ENOB 折算量化台阶（μV），有效位数低于下限即判该通道不满足测量精度要求。",
     ["有效位数", "量化台阶", "adc", "enob", "quantization", "sinad"],
     dict(rSinad=72.0, rFs=10.0, rEnobMin=10.0)),
]
