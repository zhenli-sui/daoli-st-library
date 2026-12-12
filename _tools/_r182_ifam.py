# -*- coding: utf-8 -*-
"""R182 班3 新增族（i 系）：电气计算、管网选型、能效与经济性。
"""


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "数据有效")

# i01 疏水阀排量
i01 = F(
    [("rCd", "REAL", "流量系数 0.6~0.9"), ("rArea", "REAL", "阀孔面积 mm2"),
     ("rDp", "REAL", "前后差压 bar"), ("rRho", "REAL", "冷凝水密度 kg/m3")],
    [("rG", "REAL", "排量 kg/h"), OK],
    """    rG := 0.0;                                    // 排量清零
    bOk := FALSE;                                 // 默认无效
    IF (rArea <= 0.0) OR (rRho <= 0.0) THEN       // 面积/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDp <= 0.0) OR (rCd <= 0.0) OR (rCd > 1.0) THEN   // 差压/系数越界
        RETURN;                                   // 无法排放
    END_IF;
    rA := rArea / 1000000.0;                      // mm2 → m2
    rG := 3600.0 * rCd * rA * SQRT(2.0 * rDp * 100000.0 * rRho);   // G=3600·Cd·A·√(2Δpρ)
    bOk := TRUE;                                  // 有效
    {F} := rG;                                    // 返回主值
""",
    "0.0 if (rArea<=0.0 or rRho<=0.0 or rDp<=0.0 or rCd<=0.0 or rCd>1.0) else 3600.0*rCd*(rArea/1000000.0)*(2.0*rDp*100000.0*rRho)**0.5",
    locs=[("rA", "REAL", "阀孔面积 m2")],
)

# i02 换热面积
i02 = F(
    [("rQkw", "REAL", "换热量 kW"), ("rK", "REAL", "传热系数 W/(m2·K)"),
     ("rLmtd", "REAL", "对数平均温差 K"), ("rFoul", "REAL", "污垢修正 0~1")],
    [("rArea", "REAL", "所需换热面积 m2"), OK],
    """    rArea := 0.0;                                 // 面积清零
    bOk := FALSE;                                 // 默认无效
    IF (rQkw <= 0.0) OR (rK <= 0.0) THEN          // 负荷/传热系数非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rLmtd <= 0.0) OR (rFoul <= 0.0) OR (rFoul > 1.0) THEN   // 温差/修正越界
        RETURN;                                   // 无法换热
    END_IF;
    rArea := rQkw * 1000.0 / (rK * rLmtd) / rFoul;   // A=Q/(K·ΔTm·φ)
    bOk := TRUE;                                  // 有效
    {F} := rArea;                                 // 返回主值
""",
    "0.0 if (rQkw<=0.0 or rK<=0.0 or rLmtd<=0.0 or rFoul<=0.0 or rFoul>1.0) else rQkw*1000.0/(rK*rLmtd)/rFoul",
)

# i03 电缆电压降
i03 = F(
    [("rAmp", "REAL", "负载电流 A"), ("rLen", "REAL", "线路长度 m"),
     ("rR", "REAL", "单位电阻 Ω/km"), ("rX", "REAL", "单位电抗 Ω/km"),
     ("rCos", "REAL", "功率因数"), ("rUn", "REAL", "线电压 V")],
    [("rDu", "REAL", "电压降 %"), OK],
    """    rDu := 0.0;                                   // 压降清零
    bOk := FALSE;                                 // 默认无效
    IF (rAmp <= 0.0) OR (rLen <= 0.0) OR (rUn <= 0.0) THEN   // 电流/长度/电压非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCos <= 0.0) OR (rCos > 1.0) THEN         // 功率因数越界
        RETURN;                                   // 参数非法
    END_IF;
    rSin := SQRT(1.0 - rCos * rCos);              // 正弦由恒等式求得
    rDu := 1.7320508 * rAmp * rLen * (rR * rCos + rX * rSin) / (rUn * 1000.0) * 100.0;   // ΔU%=√3IL(Rcos+Xsin)/Un
    IF rDu > 10.0 THEN                            // 超 10% 不可接受
        bOk := FALSE;                             // 明确无效
        {F} := rDu;                               // 仍回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rDu;                                   // 返回主值
""",
    "0.0 if (rAmp<=0.0 or rLen<=0.0 or rUn<=0.0 or rCos<=0.0 or rCos>1.0) else 1.7320508*rAmp*rLen*(rR*rCos+rX*(1.0-rCos*rCos)**0.5)/(rUn*1000.0)*100.0",
    locs=[("rSin", "REAL", "功率因数角正弦")],
)

# i04 三相视在功率
i04 = F(
    [("rU", "REAL", "线电压 V"), ("rI", "REAL", "线电流 A"), ("rCos", "REAL", "功率因数")],
    [("rS", "REAL", "视在功率 kVA"), ("rP", "REAL", "有功功率 kW"), OK],
    """    rS := 0.0;                                    // 视在清零
    rP := 0.0;                                    // 有功清零
    bOk := FALSE;                                 // 默认无效
    IF (rU <= 0.0) OR (rI <= 0.0) THEN            // 电压/电流非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCos <= 0.0) OR (rCos > 1.0) THEN         // 功率因数越界
        RETURN;                                   // 参数非法
    END_IF;
    rS := 1.7320508 * rU * rI / 1000.0;           // S=√3·U·I
    rP := rS * rCos;                              // P=S·cosφ
    bOk := TRUE;                                  // 有效
    {F} := rS;                                    // 返回视在主值
""",
    "0.0 if (rU<=0.0 or rI<=0.0 or rCos<=0.0 or rCos>1.0) else 1.7320508*rU*rI/1000.0",
)

# i05 无功补偿容量
i05 = F(
    [("rP", "REAL", "有功负荷 kW"), ("rCos1", "REAL", "补偿前功率因数"),
     ("rCos2", "REAL", "目标功率因数")],
    [("rQc", "REAL", "需补偿容量 kvar"), OK],
    """    rQc := 0.0;                                   // 补偿量清零
    bOk := FALSE;                                 // 默认无效
    IF (rP <= 0.0) THEN                           // 负荷非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCos1 <= 0.0) OR (rCos1 >= 1.0) THEN      // 补偿前越 (0,1)
        RETURN;                                   // 参数非法
    END_IF;
    IF (rCos2 <= rCos1) OR (rCos2 >= 1.0) THEN    // 目标须高于现值且 <1
        RETURN;                                   // 无需补偿
    END_IF;
    rT1 := SQRT(1.0 - rCos1 * rCos1) / rCos1;     // tanφ1
    rT2 := SQRT(1.0 - rCos2 * rCos2) / rCos2;     // tanφ2
    rQc := rP * (rT1 - rT2);                      // Qc=P(tanφ1-tanφ2)
    bOk := TRUE;                                  // 有效
    {F} := rQc;                                   // 返回主值
""",
    "0.0 if (rP<=0.0 or rCos1<=0.0 or rCos1>=1.0 or rCos2<=rCos1 or rCos2>=1.0) else rP*((1.0-rCos1*rCos1)**0.5/rCos1-(1.0-rCos2*rCos2)**0.5/rCos2)",
    locs=[("rT1", "REAL", "补偿前 tanφ"), ("rT2", "REAL", "目标 tanφ")],
)

# i06 变压器有功损耗
i06 = F(
    [("rP0", "REAL", "空载损耗 kW"), ("rPk", "REAL", "额定负载损耗 kW"),
     ("rS", "REAL", "实际负荷 kVA"), ("rSr", "REAL", "额定容量 kVA")],
    [("rLoss", "REAL", "总损耗 kW"), ("rEff", "REAL", "运行效率 %"), OK],
    """    rLoss := 0.0;                                 // 损耗清零
    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rP0 < 0.0) OR (rPk < 0.0) THEN            // 损耗为负
        RETURN;                                   // 参数非法
    END_IF;
    IF (rS < 0.0) OR (rSr <= 0.0) THEN            // 负荷/容量非法
        RETURN;                                   // 无法计算
    END_IF;
    rBeta := rS / rSr;                            // 负载系数
    rLoss := rP0 + rPk * rBeta * rBeta;           // P=P0+Pk·β²
    IF (rS + rLoss) <= 0.0 THEN                   // 输出为零
        RETURN;                                   // 无法算效率
    END_IF;
    rEff := rS / (rS + rLoss) * 100.0;            // η=S/(S+ΣP)
    bOk := TRUE;                                  // 有效
    {F} := rLoss;                                 // 返回损耗主值
""",
    "0.0 if (rP0<0.0 or rPk<0.0 or rS<0.0 or rSr<=0.0) else rP0+rPk*(rS/rSr)**2",
    locs=[("rBeta", "REAL", "负载系数")],
)

# i07 蓄电池充电时间
i07 = F(
    [("rCapAh", "REAL", "电池容量 Ah"), ("rDod", "REAL", "放电深度 %"),
     ("rAmp", "REAL", "充电电流 A"), ("rEff", "REAL", "充电效率 0~1")],
    [("rHours", "REAL", "充电时间 h"), OK],
    """    rHours := 0.0;                                // 时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rCapAh <= 0.0) OR (rAmp <= 0.0) THEN      // 容量/电流非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDod <= 0.0) OR (rDod > 100.0) THEN       // 放电深度越界
        RETURN;                                   // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得放大
    END_IF;
    rHours := rCapAh * rDod / 100.0 / (rAmp * rEff);   // t=Q·DoD/(I·η)
    bOk := TRUE;                                  // 有效
    {F} := rHours;                                // 返回主值
""",
    "0.0 if (rCapAh<=0.0 or rAmp<=0.0 or rDod<=0.0 or rDod>100.0 or rEff<=0.0 or rEff>1.0) else rCapAh*rDod/100.0/(rAmp*rEff)",
)

# i08 空压机泄漏率
i08 = F(
    [("rLoadSec", "REAL", "加载时间 s"), ("rUnloadSec", "REAL", "卸载时间 s"),
     ("rQrated", "REAL", "额定排气量 m3/min")],
    [("rLeakPct", "REAL", "泄漏率 %"), ("rLeakQ", "REAL", "泄漏量 m3/min"), OK],
    """    rLeakPct := 0.0;                              // 泄漏率清零
    rLeakQ := 0.0;                                // 泄漏量清零
    bOk := FALSE;                                 // 默认无效
    IF (rLoadSec <= 0.0) OR (rUnloadSec <= 0.0) THEN   // 加卸载时间非正
        RETURN;                                   // 无法判定
    END_IF;
    IF (rQrated <= 0.0) THEN                      // 排气量非正
        RETURN;                                   // 参数非法
    END_IF;
    rLeakPct := rUnloadSec / (rLoadSec + rUnloadSec) * 100.0;   // 泄漏率=卸载占比
    rLeakQ := rQrated * rLeakPct / 100.0;         // 折算泄漏量
    IF rLeakPct > 30.0 THEN                       // 超 30% 严重泄漏
        bOk := FALSE;                             // 明确置无效
        {F} := rLeakPct;                          // 仍回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rLeakPct;                              // 返回主值
""",
    "0.0 if (rLoadSec<=0.0 or rUnloadSec<=0.0 or rQrated<=0.0) else rUnloadSec/(rLoadSec+rUnloadSec)*100.0",
)

# i09 蒸汽管径（流速法）
i09 = F(
    [("rFlow", "REAL", "蒸汽质量流量 kg/h"), ("rSpec", "REAL", "比容 m3/kg"),
     ("rVel", "REAL", "允许流速 m/s")],
    [("rDia", "REAL", "所需内径 mm"), OK],
    """    rDia := 0.0;                                  // 管径清零
    bOk := FALSE;                                 // 默认无效
    IF (rFlow <= 0.0) OR (rSpec <= 0.0) THEN      // 流量/比容非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rVel <= 0.0) OR (rVel > 80.0) THEN        // 流速越界
        RETURN;                                   // 不得外推
    END_IF;
    rDia := SQRT(4.0 * rFlow / 3600.0 * rSpec / (3.14159265 * rVel)) * 1000.0;   // D=√(4Qv/(πv))
    bOk := TRUE;                                  // 有效
    {F} := rDia;                                  // 返回主值
""",
    "0.0 if (rFlow<=0.0 or rSpec<=0.0 or rVel<=0.0 or rVel>80.0) else (4.0*rFlow/3600.0*rSpec/(3.14159265*rVel))**0.5*1000.0",
)

# i10 风管管径
i10 = F(
    [("rQ", "REAL", "风量 m3/h"), ("rVel", "REAL", "管内风速 m/s")],
    [("rDia", "REAL", "管径 mm"), OK],
    """    rDia := 0.0;                                  // 管径清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rVel <= 0.0) THEN          // 风量/风速非正
        RETURN;                                   // 返回零
    END_IF;
    IF rVel > 30.0 THEN                           // 超 30 m/s 不合理
        RETURN;                                   // 参数非法
    END_IF;
    rDia := SQRT(4.0 * rQ / 3600.0 / (3.14159265 * rVel)) * 1000.0;   // D=√(4Q/(πv))
    bOk := TRUE;                                  // 有效
    {F} := rDia;                                  // 返回主值
""",
    "0.0 if (rQ<=0.0 or rVel<=0.0 or rVel>30.0) else (4.0*rQ/3600.0/(3.14159265*rVel))**0.5*1000.0",
)

# i11 变频调速节能率
i11 = F(
    [("rP1", "REAL", "工频功率 kW"), ("rQ1", "REAL", "工频流量 m3/h"),
     ("rQ2", "REAL", "变频后流量 m3/h"), ("rExp", "REAL", "指数 2~3")],
    [("rSavePct", "REAL", "节能率 %"), ("rP2", "REAL", "变频功率 kW"), OK],
    """    rSavePct := 0.0;                              // 节能率清零
    rP2 := 0.0;                                   // 变频功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rP1 <= 0.0) OR (rQ1 <= 0.0) THEN          // 功率/流量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rQ2 <= 0.0) OR (rQ2 > rQ1) THEN           // 变频流量越 (0,Q1]
        RETURN;                                   // 不得放大
    END_IF;
    IF (rExp < 2.0) OR (rExp > 3.0) THEN          // 指数越界
        RETURN;                                   // 参数非法
    END_IF;
    rP2 := rP1 * EXPT(rQ2 / rQ1, rExp);           // P∝Q^n
    rSavePct := (rP1 - rP2) / rP1 * 100.0;        // 节能率
    bOk := TRUE;                                  // 有效
    {F} := rSavePct;                              // 返回主值
""",
    "0.0 if (rP1<=0.0 or rQ1<=0.0 or rQ2<=0.0 or rQ2>rQ1 or rExp<2.0 or rExp>3.0) else (rP1-rP1*(rQ2/rQ1)**rExp)/rP1*100.0",
)

# i12 旋风除尘压降
i12 = F(
    [("rK", "REAL", "阻力系数 5~12"), ("rRho", "REAL", "气体密度 kg/m3"),
     ("rVel", "REAL", "进口风速 m/s")],
    [("rDp", "REAL", "压降 Pa"), OK],
    """    rDp := 0.0;                                   // 压降清零
    bOk := FALSE;                                 // 默认无效
    IF (rRho <= 0.0) OR (rVel <= 0.0) THEN        // 密度/风速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rK < 1.0) OR (rK > 30.0) THEN             // 阻力系数越界
        RETURN;                                   // 参数非法
    END_IF;
    rDp := 0.5 * rK * rRho * rVel * rVel;         // Δp=½·ζ·ρ·v²
    bOk := TRUE;                                  // 有效
    {F} := rDp;                                   // 返回主值
""",
    "0.0 if (rRho<=0.0 or rVel<=0.0 or rK<1.0 or rK>30.0) else 0.5*rK*rRho*rVel*rVel",
)

# i13 布袋清灰周期
i13 = F(
    [("rDpMax", "REAL", "清灰上限压差 Pa"), ("rDpClean", "REAL", "洁净压差 Pa"),
     ("rArea", "REAL", "过滤面积 m2"), ("rQ", "REAL", "风量 m3/h"),
     ("rConc", "REAL", "入口粉尘浓度 g/m3")],
    [("rHours", "REAL", "清灰周期 h"), OK],
    """    rHours := 0.0;                                // 周期清零
    bOk := FALSE;                                 // 默认无效
    IF (rDpMax <= rDpClean) OR (rDpClean < 0.0) THEN   // 压差区间非法
        RETURN;                                   // 无法判定
    END_IF;
    IF (rArea <= 0.0) OR (rQ <= 0.0) OR (rConc <= 0.0) THEN   // 面积/风量/浓度非正
        RETURN;                                   // 参数非法
    END_IF;
    rDust := rArea * (rDpMax - rDpClean) / 12000.0;   // 可积灰量≈A·Δp/比阻力
    rHours := rDust / (rQ * rConc / 1000.0);      // t=积灰量/进灰速率
    IF rHours > 720.0 THEN                        // 超 30 天
        rHours := 720.0;                          // 按最小每日一吹钳位
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rHours;                                // 返回主值
""",
    "0.0 if (rDpMax<=rDpClean or rDpClean<0.0 or rArea<=0.0 or rQ<=0.0 or rConc<=0.0) else min(720.0,(rArea*(rDpMax-rDpClean)/12000.0)/(rQ*rConc/1000.0))",
    locs=[("rDust", "REAL", "可积灰量 kg")],
)

# i14 电机启动时间
i14 = F(
    [("rJ", "REAL", "转动惯量 kg·m2"), ("rN", "REAL", "目标转速 r/min"),
     ("rTa", "REAL", "平均加速转矩 N·m"), ("rTl", "REAL", "负载转矩 N·m")],
    [("rSec", "REAL", "启动时间 s"), OK],
    """    rSec := 0.0;                                  // 时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rJ <= 0.0) OR (rN <= 0.0) THEN            // 惯量/转速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rTa <= 0.0) OR (rTl < 0.0) THEN           // 转矩非法
        RETURN;                                   // 参数非法
    END_IF;
    rDn := rTa - rTl;                             // 净加速转矩
    IF rDn <= 0.0 THEN                            // 无净加速转矩
        RETURN;                                   // 无法启动
    END_IF;
    rW := rN * 0.10472;                           // 角速度 rad/s
    rSec := rJ * rW / rDn;                        // t=Jω/(Ta-Tl)
    bOk := TRUE;                                  // 有效
    {F} := rSec;                                  // 返回主值
""",
    "0.0 if (rJ<=0.0 or rN<=0.0 or rTa<=0.0 or rTl<0.0 or (rTa-rTl)<=0.0) else rJ*(rN*0.10472)/(rTa-rTl)",
    locs=[("rDn", "REAL", "净加速转矩 N·m"), ("rW", "REAL", "角速度 rad/s")],
)

FAMS = dict(i01=i01, i02=i02, i03=i03, i04=i04, i05=i05, i06=i06, i07=i07,
            i08=i08, i09=i09, i10=i10, i11=i11, i12=i12, i13=i13, i14=i14)
