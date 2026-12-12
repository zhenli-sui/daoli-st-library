# -*- coding: utf-8 -*-
"""R182 公式族模板库：每族一段 ST 体 + 一段 python 闭式，验收向量由 emit 回代生成。

约定：
- body 用 {F} 代函数名，其余 {x} 代入参数名。
- py 只依赖 vec 里的键，且与 body 的闭式同构（越界分支用 0.0 兜底）。
- 所有除法的 ST 体必须有前置零闸（R4）。
"""


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "数据有效")

# ---------------- f01 热负荷 ----------------
f01 = F(
    [("rFlow", "REAL", "介质质量流量 kg/h"), ("rCp", "REAL", "比热 kJ/(kg·K)"),
     ("rTin", "REAL", "进口温度 ℃"), ("rTout", "REAL", "出口温度 ℃")],
    [("rQkw", "REAL", "热负荷 kW"), OK],
    """    rQkw := 0.0;                                  // 默认热负荷清零
    bOk := FALSE;                                 // 默认数据无效
    rDt := rTout - rTin;                          // 进出门温差
    IF (rFlow <= 0.0) OR (rCp <= 0.0) THEN        // 流量或比热非正
        RETURN;                                   // 仪表故障直接返回零
    END_IF;
    IF rDt < 0.0 THEN                             // 温度倒挂（探头接反/串料）
        RETURN;                                   // 不倒算负负荷
    END_IF;
    rQkw := rFlow * rCp * rDt / 3600.0;           // Q=m·cp·ΔT/3600 得 kW
    bOk := TRUE;                                  // 计算有效
    {F} := rQkw;                                  // 返回主值
""",
    "0.0 if (rFlow<=0.0 or rCp<=0.0 or rTout<rTin) else rFlow*rCp*(rTout-rTin)/3600.0",
    locs=[("rDt", "REAL", "温差 ℃")],
)

# ---------------- f02 泵/风机轴功率 ----------------
f02 = F(
    [("rRho", "REAL", "介质密度 kg/m3"), ("rQv", "REAL", "体积流量 m3/h"),
     ("rHead", "REAL", "扬程 m"), ("rEff", "REAL", "总效率 0~1")],
    [("rPkw", "REAL", "轴功率 kW"), OK],
    """    rPkw := 0.0;                                  // 轴功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rQv <= 0.0) OR (rHead <= 0.0) THEN        // 流量/扬程非正
        RETURN;                                   // 无工况返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越 (0,1]
        RETURN;                                   // 效率非法不得放大结果
    END_IF;
    rPkw := rRho * 9.81 * rQv * rHead / (3.6E6 * rEff);   // P=ρgQH/(3.6e6·η)
    bOk := TRUE;                                  // 有效
    {F} := rPkw;                                  // 返回主值
""",
    "0.0 if (rQv<=0.0 or rHead<=0.0 or rEff<=0.0 or rEff>1.0) else rRho*9.81*rQv*rHead/(3.6e6*rEff)",
)

# ---------------- f03 达西压降 ----------------
f03 = F(
    [("rFric", "REAL", "沿程阻力系数 λ"), ("rLen", "REAL", "管长 m"), ("rDia", "REAL", "内径 m"),
     ("rRho", "REAL", "密度 kg/m3"), ("rVel", "REAL", "流速 m/s")],
    [("rDp", "REAL", "沿程压降 kPa"), OK],
    """    rDp := 0.0;                                   // 压降清零
    bOk := FALSE;                                 // 默认无效
    IF (rDia <= 0.0) OR (rRho <= 0.0) THEN        // 几何/密度非正
        RETURN;                                   // 参数非法返回零
    END_IF;
    IF (rLen <= 0.0) OR (rVel <= 0.0) THEN        // 无流量无压降
        RETURN;                                   // 静置工况返回零
    END_IF;
    rDp := rFric * rLen / rDia * rRho * rVel * rVel / 2000.0;   // Δp=λ(L/D)(ρv²/2)，Pa→kPa
    bOk := TRUE;                                  // 有效
    {F} := rDp;                                   // 返回主值
""",
    "0.0 if (rDia<=0.0 or rRho<=0.0 or rLen<=0.0 or rVel<=0.0) else rFric*rLen/rDia*rRho*rVel*rVel/2000.0",
)

# ---------------- f04 带式输送机输送能力 ----------------
f04 = F(
    [("rArea", "REAL", "料流截面积 m2"), ("rVel", "REAL", "带速 m/s"),
     ("rBulk", "REAL", "散料堆密度 t/m3"), ("rFill", "REAL", "装载系数 0~1")],
    [("rCap", "REAL", "输送能力 t/h"), OK],
    """    rCap := 0.0;                                  // 能力清零
    bOk := FALSE;                                 // 默认无效
    IF (rArea <= 0.0) OR (rVel <= 0.0) THEN       // 截面/带速非正
        RETURN;                                   // 停机返回零
    END_IF;
    IF (rFill <= 0.0) OR (rFill > 1.0) THEN       // 装载系数越 (0,1]
        RETURN;                                   // 不得按 >1 放大
    END_IF;
    rCap := rArea * rVel * rBulk * rFill * 3600.0;   // Q=A·v·ρ·φ·3600/1000
    bOk := TRUE;                                  // 有效
    {F} := rCap;                                  // 返回主值
""",
    "0.0 if (rArea<=0.0 or rVel<=0.0 or rFill<=0.0 or rFill>1.0) else rArea*rVel*rBulk*rFill*3600.0",
)

# ---------------- f05 干燥蒸发量 ----------------
f05 = F(
    [("rFeed", "REAL", "湿料量 kg/h"), ("rW1", "REAL", "初含水率 % 湿基"),
     ("rW2", "REAL", "终含水率 % 湿基")],
    [("rEvap", "REAL", "蒸发水量 kg/h"), OK],
    """    rEvap := 0.0;                                 // 蒸发量清零
    bOk := FALSE;                                 // 默认无效
    IF (rFeed <= 0.0) THEN                        // 进料非正
        RETURN;                                   // 停线返回零
    END_IF;
    IF (rW1 <= rW2) OR (rW2 < 0.0) OR (rW2 >= 100.0) THEN   // 含水率区间非法
        RETURN;                                   // 不得反算"增湿"
    END_IF;
    rEvap := rFeed * (rW1 - rW2) / (100.0 - rW2);   // 湿基折算干基守恒
    bOk := TRUE;                                  // 有效
    {F} := rEvap;                                 // 返回主值
""",
    "0.0 if (rFeed<=0.0 or rW1<=rW2 or rW2<0.0 or rW2>=100.0) else rFeed*(rW1-rW2)/(100.0-rW2)",
)

# ---------------- f06 稀释/配液浓度 ----------------
f06 = F(
    [("rC1", "REAL", "原液浓度 g/L"), ("rV1", "REAL", "原液体积 m3"), ("rV2", "REAL", "稀释水体积 m3")],
    [("rC2", "REAL", "混合后浓度 g/L"), OK],
    """    rC2 := 0.0;                                   // 混合浓度清零
    bOk := FALSE;                                 // 默认无效
    IF (rC1 <= 0.0) OR (rV1 <= 0.0) THEN          // 原液无效
        RETURN;                                   // 返回零
    END_IF;
    IF rV2 < 0.0 THEN                             // 加水体积为负
        RETURN;                                   // 物理不可能
    END_IF;
    rC2 := rC1 * rV1 / (rV1 + rV2);               // 溶质守恒 C2=C1V1/(V1+V2)
    bOk := TRUE;                                  // 有效
    {F} := rC2;                                   // 返回主值
""",
    "0.0 if (rC1<=0.0 or rV1<=0.0 or rV2<0.0) else rC1*rV1/(rV1+rV2)",
)

# ---------------- f07 浓缩池面积 ----------------
f07 = F(
    [("rQ", "REAL", "进料流量 m3/h"), ("rVs", "REAL", "沉降速度 m/h"), ("rSafe", "REAL", "安全系数 ≥1")],
    [("rArea", "REAL", "所需沉降面积 m2"), OK],
    """    rArea := 0.0;                                 // 面积清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rVs <= 0.0) THEN           // 流量/沉速非正
        RETURN;                                   // 无法计算
    END_IF;
    IF rSafe < 1.0 THEN                           // 安全系数不足
        RETURN;                                   // 不得小于 1
    END_IF;
    rArea := rQ / rVs * rSafe;                    // A=Q/v·k（浓缩池固体通量）
    bOk := TRUE;                                  // 有效
    {F} := rArea;                                 // 返回主值
""",
    "0.0 if (rQ<=0.0 or rVs<=0.0 or rSafe<1.0) else rQ/rVs*rSafe",
)

# ---------------- f08 螺旋输送量 ----------------
f08 = F(
    [("rDia", "REAL", "螺旋直径 m"), ("rPitch", "REAL", "螺距 m"), ("rRpm", "REAL", "转速 r/min"),
     ("rBulk", "REAL", "堆密度 t/m3"), ("rPsi", "REAL", "填充系数 0~1")],
    [("rCap", "REAL", "输送量 t/h"), OK],
    """    rCap := 0.0;                                  // 输送量清零
    bOk := FALSE;                                 // 默认无效
    IF (rDia <= 0.0) OR (rPitch <= 0.0) THEN      // 螺旋几何非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rRpm <= 0.0) OR (rPsi <= 0.0) OR (rPsi > 1.0) THEN   // 转速/填充越界
        RETURN;                                   // 不得超填充运行
    END_IF;
    rCap := 0.7854 * rDia * rDia * rPitch * rRpm * 60.0 * rBulk * rPsi;   // Q=(π/4)D²·P·n·60·ρ·ψ
    bOk := TRUE;                                  // 有效
    {F} := rCap;                                  // 返回主值
""",
    "0.0 if (rDia<=0.0 or rPitch<=0.0 or rRpm<=0.0 or rPsi<=0.0 or rPsi>1.0) else 0.7854*rDia*rDia*rPitch*rRpm*60.0*rBulk*rPsi",
)

# ---------------- f09 孔板差压流量 ----------------
f09 = F(
    [("rCd", "REAL", "流出系数 0.6~0.62"), ("rArea", "REAL", "开孔面积 m2"),
     ("rDp", "REAL", "差压 Pa"), ("rRho", "REAL", "密度 kg/m3")],
    [("rQm", "REAL", "质量流量 kg/s"), OK],
    """    rQm := 0.0;                                   // 流量清零
    bOk := FALSE;                                 // 默认无效
    IF (rArea <= 0.0) OR (rRho <= 0.0) THEN       // 面积/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF rDp <= 0.0 THEN                            // 无差压
        RETURN;                                   // 静流返回零
    END_IF;
    rQm := rCd * rArea * SQRT(2.0 * rDp / rRho) * rRho;   // qm=Cd·A·√(2Δp/ρ)·ρ
    bOk := TRUE;                                  // 有效
    {F} := rQm;                                   // 返回主值
""",
    "0.0 if (rArea<=0.0 or rRho<=0.0 or rDp<=0.0) else rCd*rArea*(2.0*rDp/rRho)**0.5*rRho",
)

# ---------------- f10 制冷 COP ----------------
f10 = F(
    [("rQevap", "REAL", "蒸发侧制冷量 kW"), ("rPel", "REAL", "压缩机输入电功率 kW")],
    [("rCop", "REAL", "能效比 COP"), OK],
    """    rCop := 0.0;                                  // COP 清零
    bOk := FALSE;                                 // 默认无效
    IF (rQevap <= 0.0) OR (rPel <= 0.0) THEN      // 冷量/功率非正
        RETURN;                                   // 停机返回零
    END_IF;
    rCop := rQevap / rPel;                        // COP=Qe/Pel
    IF (rCop < 1.0) OR (rCop > 12.0) THEN         // 越物理区间
        rCop := 0.0;                              // 判仪表/工况异常
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rCop;                                  // 返回主值
""",
    "0.0 if (rQevap<=0.0 or rPel<=0.0) else (0.0 if (rQevap/rPel<1.0 or rQevap/rPel>12.0) else rQevap/rPel)",
)

# ---------------- f11 蒸汽耗量 ----------------
f11 = F(
    [("rQkw", "REAL", "热负荷 kW"), ("rLatent", "REAL", "汽化潜热 kJ/kg"),
     ("rSubcool", "REAL", "冷凝水过冷修正 0~1")],
    [("rSteam", "REAL", "蒸汽耗量 kg/h"), OK],
    """    rSteam := 0.0;                                // 汽耗清零
    bOk := FALSE;                                 // 默认无效
    IF (rQkw <= 0.0) OR (rLatent <= 0.0) THEN     // 负荷/潜热非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSubcool <= 0.0) OR (rSubcool > 1.0) THEN // 过冷修正越界
        RETURN;                                   // 不得反向增益
    END_IF;
    rSteam := rQkw * 3600.0 / (rLatent * rSubcool);   // G=Q·3600/(r·η)
    bOk := TRUE;                                  // 有效
    {F} := rSteam;                                // 返回主值
""",
    "0.0 if (rQkw<=0.0 or rLatent<=0.0 or rSubcool<=0.0 or rSubcool>1.0) else rQkw*3600.0/(rLatent*rSubcool)",
)

# ---------------- f12 调节阀 Cv ----------------
f12 = F(
    [("rQ", "REAL", "液体流量 m3/h"), ("rSg", "REAL", "相对密度 水=1"),
     ("rDp", "REAL", "阀前后差压 bar")],
    [("rCv", "REAL", "流量系数 Cv"), OK],
    """    rCv := 0.0;                                   // Cv 清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rSg <= 0.0) THEN           // 流量/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF rDp <= 0.0 THEN                            // 无差压
        RETURN;                                   // 无法选型
    END_IF;
    rCv := rQ * 4.4029 * SQRT(rSg / rDp);         // Cv=Q(gpm)·√(SG/Δp)，1m3/h=4.4029gpm
    bOk := TRUE;                                  // 有效
    {F} := rCv;                                   // 返回主值
""",
    "0.0 if (rQ<=0.0 or rSg<=0.0 or rDp<=0.0) else rQ*4.4029*(rSg/rDp)**0.5",
)

# ---------------- f13 轴承 L10 寿命 ----------------
f13 = F(
    [("rC", "REAL", "基本额定动载荷 kN"), ("rP", "REAL", "当量动载荷 kN"), ("rRpm", "REAL", "转速 r/min")],
    [("rL10h", "REAL", "基本额定寿命 h"), OK],
    """    rL10h := 0.0;                                 // 寿命清零
    bOk := FALSE;                                 // 默认无效
    IF (rC <= 0.0) OR (rP <= 0.0) OR (rRpm <= 0.0) THEN   // 载荷/转速非正
        RETURN;                                   // 返回零
    END_IF;
    IF rP > 0.5 * rC THEN                         // 当量载荷过大
        rL10h := 0.0;                             // 寿命不可信
        RETURN;                                   // 保留无效标志
    END_IF;
    rL10h := EXPT(rC / rP, 3.0) * 1000000.0 / (60.0 * rRpm);   // L10h=(C/P)³·10⁶/(60n)
    bOk := TRUE;                                  // 有效
    {F} := rL10h;                                 // 返回主值
""",
    "0.0 if (rC<=0.0 or rP<=0.0 or rRpm<=0.0 or rP>0.5*rC) else (rC/rP)**3*1000000.0/(60.0*rRpm)",
)

# ---------------- f14 液压缸出力 ----------------
f14 = F(
    [("rPbar", "REAL", "工作压力 bar"), ("rAmm2", "REAL", "有效作用面积 mm2"),
     ("rMech", "REAL", "机械效率 0~1")],
    [("rForce", "REAL", "输出推力 kN"), OK],
    """    rForce := 0.0;                                // 推力清零
    bOk := FALSE;                                 // 默认无效
    IF (rPbar <= 0.0) OR (rAmm2 <= 0.0) THEN      // 压力/面积非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rMech <= 0.0) OR (rMech > 1.0) THEN       // 效率越界
        RETURN;                                   // 不得放大
    END_IF;
    rForce := rPbar * rAmm2 / 10000.0 * rMech;    // F=p·A（bar·mm²→kN 除 1e4）
    bOk := TRUE;                                  // 有效
    {F} := rForce;                                // 返回主值
""",
    "0.0 if (rPbar<=0.0 or rAmm2<=0.0 or rMech<=0.0 or rMech>1.0) else rPbar*rAmm2/10000.0*rMech",
)

# ---------------- f15 焊接线能量 ----------------
f15 = F(
    [("rVolt", "REAL", "电弧电压 V"), ("rAmp", "REAL", "焊接电流 A"),
     ("rSpeed", "REAL", "焊接速度 mm/min"), ("rEff", "REAL", "热效率 0~1")],
    [("rHi", "REAL", "线能量 kJ/mm"), OK],
    """    rHi := 0.0;                                   // 线能量清零
    bOk := FALSE;                                 // 默认无效
    IF (rVolt <= 0.0) OR (rAmp <= 0.0) THEN       // 电参数非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSpeed <= 0.0) OR (rEff <= 0.0) OR (rEff > 1.0) THEN   // 速度/效率越界
        RETURN;                                   // 不得放大线能量
    END_IF;
    rHi := rVolt * rAmp * 60.0 * rEff / (1000.0 * rSpeed);   // HI=U·I·60·η/(1000·v)
    bOk := TRUE;                                  // 有效
    {F} := rHi;                                   // 返回主值
""",
    "0.0 if (rVolt<=0.0 or rAmp<=0.0 or rSpeed<=0.0 or rEff<=0.0 or rEff>1.0) else rVolt*rAmp*60.0*rEff/(1000.0*rSpeed)",
)

# ---------------- f16 电镀电流 ----------------
f16 = F(
    [("rAreaDm2", "REAL", "受镀面积 dm2"), ("rDens", "REAL", "电流密度 A/dm2"),
     ("rEff", "REAL", "电流效率 0~1")],
    [("rAmp", "REAL", "整流器输出电流 A"), OK],
    """    rAmp := 0.0;                                  // 电流清零
    bOk := FALSE;                                 // 默认无效
    IF (rAreaDm2 <= 0.0) OR (rDens <= 0.0) THEN   // 面积/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得超 100%
    END_IF;
    rAmp := rAreaDm2 * rDens / rEff;              // I=A·J/η
    bOk := TRUE;                                  // 有效
    {F} := rAmp;                                  // 返回主值
""",
    "0.0 if (rAreaDm2<=0.0 or rDens<=0.0 or rEff<=0.0 or rEff>1.0) else rAreaDm2*rDens/rEff",
)

# ---------------- f17 阳极氧化膜厚 ----------------
f17 = F(
    [("rDens", "REAL", "电流密度 A/dm2"), ("rTime", "REAL", "氧化时间 min"),
     ("rRatio", "REAL", "膜厚生成比 um/(A·min·dm-2)")],
    [("rFilm", "REAL", "氧化膜厚 um"), OK],
    """    rFilm := 0.0;                                 // 膜厚清零
    bOk := FALSE;                                 // 默认无效
    IF (rDens <= 0.0) OR (rTime <= 0.0) THEN      // 密度/时间非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rRatio <= 0.0) OR (rRatio > 1.0) THEN     // 生成比越界（硫酸法约 0.3~0.4）
        RETURN;                                   // 不得外推
    END_IF;
    rFilm := rRatio * rDens * rTime;              // δ=k·J·t
    bOk := TRUE;                                  // 有效
    {F} := rFilm;                                 // 返回主值
""",
    "0.0 if (rDens<=0.0 or rTime<=0.0 or rRatio<=0.0 or rRatio>1.0) else rRatio*rDens*rTime",
)

# ---------------- f18 CSTR 停留时间 ----------------
f18 = F(
    [("rVol", "REAL", "有效容积 m3"), ("rQ", "REAL", "进料流量 m3/h")],
    [("rTau", "REAL", "水力停留时间 h"), OK],
    """    rTau := 0.0;                                  // 停留时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rVol <= 0.0) OR (rQ <= 0.0) THEN          // 容积/流量非正
        RETURN;                                   // 返回零
    END_IF;
    rTau := rVol / rQ;                            // τ=V/Q
    IF rTau > 240.0 THEN                          // 超 10 天异常
        rTau := 0.0;                              // 判流量计失效
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rTau;                                  // 返回主值
""",
    "0.0 if (rVol<=0.0 or rQ<=0.0) else (0.0 if rVol/rQ>240.0 else rVol/rQ)",
)

# ---------------- f19 Fenske 最小理论板 ----------------
f19 = F(
    [("rXd", "REAL", "塔顶轻组分摩尔分数"), ("rXb", "REAL", "塔底轻组分摩尔分数"),
     ("rAlpha", "REAL", "相对挥发度 >1")],
    [("rNmin", "REAL", "最小理论板数"), OK],
    """    rNmin := 0.0;                                 // 板数清零
    bOk := FALSE;                                 // 默认无效
    IF (rXd <= 0.0) OR (rXd >= 1.0) OR (rXb <= 0.0) OR (rXb >= 1.0) THEN   // 摩尔分数越 (0,1)
        RETURN;                                   // 无法计算
    END_IF;
    IF (rAlpha <= 1.0) OR (rXd <= rXb) THEN       // 无分离可能
        RETURN;                                   // 返回零
    END_IF;
    rNmin := LN(rXd / (1.0 - rXd) * (1.0 - rXb) / rXb) / LN(rAlpha);   // Fenske 式
    bOk := TRUE;                                  // 有效
    {F} := rNmin;                                 // 返回主值
""",
    "0.0 if (rXd<=0.0 or rXd>=1.0 or rXb<=0.0 or rXb>=1.0 or rAlpha<=1.0 or rXd<=rXb) else math.log(rXd/(1.0-rXd)*(1.0-rXb)/rXb)/math.log(rAlpha)",
)

# ---------------- f20 结晶收率 ----------------
f20 = F(
    [("rC0", "REAL", "初始溶质浓度 kg/m3"), ("rCs", "REAL", "饱和浓度 kg/m3"),
     ("rVol", "REAL", "母液体积 m3"), ("rPur", "REAL", "晶体纯度 0~1")],
    [("rYield", "REAL", "晶体收量 kg"), OK],
    """    rYield := 0.0;                                // 收量清零
    bOk := FALSE;                                 // 默认无效
    IF (rC0 <= 0.0) OR (rVol <= 0.0) THEN         // 浓度/体积非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rCs < 0.0) OR (rC0 <= rCs) THEN           // 未过饱和
        RETURN;                                   // 无晶析出
    END_IF;
    IF (rPur <= 0.0) OR (rPur > 1.0) THEN         // 纯度越界
        RETURN;                                   // 不得外推
    END_IF;
    rYield := (rC0 - rCs) * rVol * rPur;          // Y=(C0-Cs)·V·p
    bOk := TRUE;                                  // 有效
    {F} := rYield;                                // 返回主值
""",
    "0.0 if (rC0<=0.0 or rVol<=0.0 or rCs<0.0 or rC0<=rCs or rPur<=0.0 or rPur>1.0) else (rC0-rCs)*rVol*rPur",
)

# ---------------- f21 锅炉反平衡效率 ----------------
f21 = F(
    [("rO2", "REAL", "排烟氧含量 %"), ("rTgas", "REAL", "排烟温度 ℃"),
     ("rTamb", "REAL", "基准温度 ℃"), ("rLoss", "REAL", "其他散热损失 %")],
    [("rEff", "REAL", "锅炉效率 %"), OK],
    """    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rO2 < 0.0) OR (rO2 >= 21.0) THEN          // 氧含量越 [0,21)
        RETURN;                                   // 氧表失效
    END_IF;
    IF (rTgas <= rTamb) OR (rLoss < 0.0) OR (rLoss >= 100.0) THEN   // 温度/损失越界
        RETURN;                                   // 无法反平衡
    END_IF;
    rLossQg := (rTgas - rTamb) * (0.68 / (21.0 - rO2) + 0.006);   // q2=ΔT·(0.68/(21-O2)+0.006)
    rEff := 100.0 - rLossQg - rLoss;              // 反平衡效率
    IF rEff < 40.0 THEN                           // 低于 40% 不可信
        rEff := 0.0;                              // 判数据异常
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rEff;                                  // 返回主值
""",
    "0.0 if (rO2<0.0 or rO2>=21.0 or rTgas<=rTamb or rLoss<0.0 or rLoss>=100.0) else (0.0 if (100.0-(rTgas-rTamb)*(0.68/(21.0-rO2)+0.006)-rLoss)<40.0 else 100.0-(rTgas-rTamb)*(0.68/(21.0-rO2)+0.006)-rLoss)",
    locs=[("rLossQg", "REAL", "排烟损失 %")],
)

# ---------------- f22 变压器负载率 ----------------
f22 = F(
    [("rS", "REAL", "视在负荷 kVA"), ("rSr", "REAL", "额定容量 kVA"),
     ("rTamb", "REAL", "环境温度 ℃"), ("rRated", "REAL", "额定环境温度 ℃")],
    [("rLoadPct", "REAL", "负载率 %"), OK],
    """    rLoadPct := 0.0;                              // 负载率清零
    bOk := FALSE;                                 // 默认无效
    IF (rS < 0.0) OR (rSr <= 0.0) THEN            // 负荷/容量非法
        RETURN;                                   // 返回零
    END_IF;
    IF rTamb < -40.0 THEN                         // 温度量程外
        RETURN;                                   // 判探头失效
    END_IF;
    rLoadPct := rS / rSr * 100.0;                 // 负载率=S/Sr
    IF rTamb > rRated THEN                        // 高温降容
        rLoadPct := rLoadPct * (1.0 + 0.008 * (rTamb - rRated));   // 每超 1℃ 折算 +0.8%
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rLoadPct;                              // 返回主值
""",
    "0.0 if (rS<0.0 or rSr<=0.0 or rTamb<-40.0) else (rS/rSr*100.0*(1.0+0.008*(rTamb-rRated)) if rTamb>rRated else rS/rSr*100.0)",
)

# ---------------- f23 电缆载流量修正 ----------------
f23 = F(
    [("rBase", "REAL", "基准载流量 A"), ("kTemp", "REAL", "温度修正系数"),
     ("kGroup", "REAL", "成组敷设系数"), ("kSoil", "REAL", "土壤热阻系数")],
    [("rAmp", "REAL", "修正后载流量 A"), OK],
    """    rAmp := 0.0;                                  // 载流量清零
    bOk := FALSE;                                 // 默认无效
    IF (rBase <= 0.0) THEN                        // 基准值非正
        RETURN;                                   // 返回零
    END_IF;
    IF (kTemp <= 0.0) OR (kTemp > 1.5) THEN       // 温度系数越界
        RETURN;                                   // 不得放大过 1.5
    END_IF;
    IF (kGroup <= 0.0) OR (kGroup > 1.0) THEN     // 成组只会降容
        RETURN;                                   // 系数非法
    END_IF;
    IF (kSoil <= 0.0) OR (kSoil > 1.5) THEN       // 土壤系数越界
        RETURN;                                   // 系数非法
    END_IF;
    rAmp := rBase * kTemp * kGroup * kSoil;       // Iz=Ib·k1·k2·k3
    bOk := TRUE;                                  // 有效
    {F} := rAmp;                                  // 返回主值
""",
    "0.0 if (rBase<=0.0 or kTemp<=0.0 or kTemp>1.5 or kGroup<=0.0 or kGroup>1.0 or kSoil<=0.0 or kSoil>1.5) else rBase*kTemp*kGroup*kSoil",
)

# ---------------- f24 电机负载率 ----------------
f24 = F(
    [("rPshaft", "REAL", "实测轴功率 kW"), ("rPrated", "REAL", "额定功率 kW"),
     ("rEff", "REAL", "实测效率 0~1")],
    [("rLf", "REAL", "负载率 %"), OK],
    """    rLf := 0.0;                                   // 负载率清零
    bOk := FALSE;                                 // 默认无效
    IF (rPshaft < 0.0) OR (rPrated <= 0.0) THEN   // 功率非法
        RETURN;                                   // 返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得外推
    END_IF;
    rLf := rPshaft / rPrated * 100.0;             // LF=P/Pn
    IF rLf > 130.0 THEN                           // 超 1.3 倍额定
        rLf := 0.0;                               // 判数据异常
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rLf;                                   // 返回主值
""",
    "0.0 if (rPshaft<0.0 or rPrated<=0.0 or rEff<=0.0 or rEff>1.0) else (0.0 if rPshaft/rPrated*100.0>130.0 else rPshaft/rPrated*100.0)",
)

# ---------------- f25 风机相似定律 ----------------
f25 = F(
    [("rP1", "REAL", "原工况功率 kW"), ("rN1", "REAL", "原转速 r/min"), ("rN2", "REAL", "新转速 r/min")],
    [("rP2", "REAL", "新工况功率 kW"), OK],
    """    rP2 := 0.0;                                   // 新功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rP1 <= 0.0) OR (rN1 <= 0.0) OR (rN2 <= 0.0) THEN   // 参数非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rN2 / rN1 > 1.3) OR (rN2 / rN1 < 0.3) THEN   // 变速比越 [0.3,1.3]
        RETURN;                                   // 超范围相似定律失效
    END_IF;
    rP2 := rP1 * EXPT(rN2 / rN1, 3.0);            // P∝n³
    bOk := TRUE;                                  // 有效
    {F} := rP2;                                   // 返回主值
""",
    "0.0 if (rP1<=0.0 or rN1<=0.0 or rN2<=0.0 or rN2/rN1>1.3 or rN2/rN1<0.3) else rP1*(rN2/rN1)**3",
)

# ---------------- f26 搅拌雷诺数 ----------------
f26 = F(
    [("rRho", "REAL", "密度 kg/m3"), ("rRpm", "REAL", "转速 r/min"),
     ("rDia", "REAL", "桨叶直径 m"), ("rMu", "REAL", "粘度 Pa·s")],
    [("rRe", "REAL", "搅拌雷诺数"), OK],
    """    rRe := 0.0;                                   // 雷诺数清零
    bOk := FALSE;                                 // 默认无效
    IF (rRho <= 0.0) OR (rRpm <= 0.0) THEN        // 密度/转速非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDia <= 0.0) OR (rMu <= 0.0) THEN         // 几何/粘度非正
        RETURN;                                   // 不得除零
    END_IF;
    rRe := rRho * (rRpm / 60.0) * rDia * rDia / rMu;   // Re=ρnD²/μ
    bOk := TRUE;                                  // 有效
    {F} := rRe;                                   // 返回主值
""",
    "0.0 if (rRho<=0.0 or rRpm<=0.0 or rDia<=0.0 or rMu<=0.0) else rRho*(rRpm/60.0)*rDia*rDia/rMu",
)

# ---------------- f27 电除尘 Deutsch 效率 ----------------
f27 = F(
    [("rW", "REAL", "驱进速度 m/s"), ("rArea", "REAL", "收尘极面积 m2"), ("rQ", "REAL", "烟气量 m3/s")],
    [("rEta", "REAL", "除尘效率 %"), OK],
    """    rEta := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rW <= 0.0) OR (rArea <= 0.0) THEN         // 驱进速度/面积非正
        RETURN;                                   // 返回零
    END_IF;
    IF rQ <= 0.0 THEN                             // 烟气量为零
        RETURN;                                   // 无法计算
    END_IF;
    rEta := (1.0 - EXP(-rW * rArea / rQ)) * 100.0;   // Deutsch: η=1-e^(-wA/Q)
    bOk := TRUE;                                  // 有效
    {F} := rEta;                                  // 返回主值
""",
    "0.0 if (rW<=0.0 or rArea<=0.0 or rQ<=0.0) else (1.0-math.exp(-rW*rArea/rQ))*100.0",
)

# ---------------- f28 袋式除尘气布比 ----------------
f28 = F(
    [("rQ", "REAL", "处理风量 m3/h"), ("rArea", "REAL", "有效过滤面积 m2")],
    [("rRatio", "REAL", "气布比 m/min"), OK],
    """    rRatio := 0.0;                                // 气布比清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rArea <= 0.0) THEN         // 风量/面积非正
        RETURN;                                   // 返回零
    END_IF;
    rRatio := rQ / rArea / 60.0;                  // 气布比=(Q/60)/A
    IF rRatio > 3.0 THEN                          // 超 3 m/min
        rRatio := 0.0;                            // 滤袋必糊袋
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rRatio;                                // 返回主值
""",
    "0.0 if (rQ<=0.0 or rArea<=0.0) else (0.0 if rQ/rArea/60.0>3.0 else rQ/rArea/60.0)",
)

# ---------------- f29 SCR 还原剂耗量 ----------------
f29 = F(
    [("rFlue", "REAL", "烟气量 Nm3/h"), ("rNoxIn", "REAL", "入口 NOx mg/Nm3"),
     ("rNoxOut", "REAL", "出口 NOx mg/Nm3"), ("rNratio", "REAL", "氨氮摩尔比 0.8~1.2")],
    [("rNh3", "REAL", "氨耗量 kg/h"), OK],
    """    rNh3 := 0.0;                                  // 氨耗清零
    bOk := FALSE;                                 // 默认无效
    IF (rFlue <= 0.0) OR (rNoxIn <= 0.0) THEN     // 烟气/入口浓度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rNoxOut < 0.0) OR (rNoxOut >= rNoxIn) THEN   // 出口不低于入口
        RETURN;                                   // 无脱除量
    END_IF;
    IF (rNratio < 0.8) OR (rNratio > 1.2) THEN    // 摩尔比越界
        RETURN;                                   // 氨逃逸或效率不足
    END_IF;
    rNh3 := rFlue * (rNoxIn - rNoxOut) * 1.0E-6 * 17.0 / 46.0 * rNratio;   // NH3=Q·ΔNOx·(17/46)·NSR
    bOk := TRUE;                                  // 有效
    {F} := rNh3;                                  // 返回主值
""",
    "0.0 if (rFlue<=0.0 or rNoxIn<=0.0 or rNoxOut<0.0 or rNoxOut>=rNoxIn or rNratio<0.8 or rNratio>1.2) else rFlue*(rNoxIn-rNoxOut)*1.0e-6*17.0/46.0*rNratio",
)

# ---------------- f30 电池 SOC 安时积分 ----------------
f30 = F(
    [("rSoc0", "REAL", "上一周期 SOC %"), ("rCurr", "REAL", "电流 A 充电为正"),
     ("rDt", "REAL", "周期 s"), ("rCapAh", "REAL", "额定容量 Ah")],
    [("rSoc", "REAL", "本期 SOC %"), OK],
    """    rSoc := 0.0;                                  // SOC 清零
    bOk := FALSE;                                 // 默认无效
    IF (rCapAh <= 0.0) OR (rDt <= 0.0) THEN       // 容量/周期非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSoc0 < 0.0) OR (rSoc0 > 100.0) THEN      // 上期 SOC 越界
        RETURN;                                   // 判初值失效
    END_IF;
    rSoc := rSoc0 + rCurr * rDt / 3600.0 / rCapAh * 100.0;   // ΔSOC=I·Δt/(3600·Cn)
    IF rSoc > 100.0 THEN                          // 上封顶
        rSoc := 100.0;                            // 满充钳位
    END_IF;
    IF rSoc < 0.0 THEN                            // 下封底
        rSoc := 0.0;                              // 放空钳位
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rSoc;                                  // 返回主值
""",
    "0.0 if (rCapAh<=0.0 or rDt<=0.0 or rSoc0<0.0 or rSoc0>100.0) else min(100.0,max(0.0,rSoc0+rCurr*rDt/3600.0/rCapAh*100.0))",
)

# ---------------- f31 超级电容可释放能量 ----------------
f31 = F(
    [("rCapF", "REAL", "电容量 F"), ("rV1", "REAL", "放电初压 V"), ("rV2", "REAL", "放电终压 V")],
    [("rWh", "REAL", "可释放能量 Wh"), OK],
    """    rWh := 0.0;                                   // 能量清零
    bOk := FALSE;                                 // 默认无效
    IF rCapF <= 0.0 THEN                          // 电容非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rV1 <= 0.0) OR (rV2 < 0.0) OR (rV1 <= rV2) THEN   // 电压关系非法
        RETURN;                                   // 无可用能量
    END_IF;
    rWh := 0.5 * rCapF * (rV1 * rV1 - rV2 * rV2) / 3600.0;   // E=½C(V1²-V2²)/3600
    bOk := TRUE;                                  // 有效
    {F} := rWh;                                   // 返回主值
""",
    "0.0 if (rCapF<=0.0 or rV1<=0.0 or rV2<0.0 or rV1<=rV2) else 0.5*rCapF*(rV1*rV1-rV2*rV2)/3600.0",
)

# ---------------- f32 飞轮储能 ----------------
f32 = F(
    [("rJ", "REAL", "转动惯量 kg·m2"), ("rN1", "REAL", "初转速 r/min"), ("rN2", "REAL", "终转速 r/min")],
    [("rMwh", "REAL", "可释放能量 MJ"), OK],
    """    rMwh := 0.0;                                  // 能量清零
    bOk := FALSE;                                 // 默认无效
    IF rJ <= 0.0 THEN                             // 惯量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rN1 <= 0.0) OR (rN1 <= rN2) THEN          // 转速关系非法
        RETURN;                                   // 无可用能量
    END_IF;
    rW1 := rN1 * 0.10472;                         // rad/s = rpm·2π/60
    rW2 := rN2 * 0.10472;                         // 终角速度
    rMwh := 0.5 * rJ * (rW1 * rW1 - rW2 * rW2) / 1.0E6;   // E=½J(ω1²-ω2²)
    bOk := TRUE;                                  // 有效
    {F} := rMwh;                                  // 返回主值
""",
    "0.0 if (rJ<=0.0 or rN1<=0.0 or rN1<=rN2) else 0.5*rJ*((rN1*0.10472)**2-(rN2*0.10472)**2)/1.0e6",
    locs=[("rW1", "REAL", "初角速度 rad/s"), ("rW2", "REAL", "终角速度 rad/s")],
)

# ---------------- f33 电解槽制氢效率 ----------------
f33 = F(
    [("rH2", "REAL", "产氢量 Nm3/h"), ("rVolt", "REAL", "整槽直流电压 V（多片串联）"), ("rAmp", "REAL", "电流 kA")],
    [("rEff", "REAL", "电解效率 %"), OK],
    """    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rH2 <= 0.0) OR (rVolt <= 0.0) OR (rAmp <= 0.0) THEN   // 参数非正
        RETURN;                                   // 返回零
    END_IF;
    rPdc := rVolt * rAmp;                         // 直流功率 kW（V·kA）
    rEff := rH2 * 3.54 / rPdc * 100.0;            // 效率=H2·HHV3.54kWh/Nm3/Pdc
    IF rEff > 100.0 THEN                          // 超 100% 不成立
        rEff := 0.0;                              // 判计量错误
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rEff;                                  // 返回主值
""",
    "0.0 if (rH2<=0.0 or rVolt<=0.0 or rAmp<=0.0) else (0.0 if rH2*3.54/(rVolt*rAmp)*100.0>100.0 else rH2*3.54/(rVolt*rAmp)*100.0)",
    locs=[("rPdc", "REAL", "直流功率 kW")],
)

# ---------------- f34 光伏温度降额 ----------------
f34 = F(
    [("rPstc", "REAL", "标准测试功率 kWp"), ("rGhi", "REAL", "辐照度 W/m2"),
     ("rTcell", "REAL", "电池温度 ℃"), ("rGamma", "REAL", "功率温度系数 1/℃")],
    [("rPac", "REAL", "修正输出功率 kW"), OK],
    """    rPac := 0.0;                                  // 功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rPstc <= 0.0) OR (rGhi < 0.0) THEN        // 铭牌/辐照非法
        RETURN;                                   // 返回零
    END_IF;
    IF (rTcell < -40.0) OR (rTcell > 100.0) THEN  // 电池温度越界
        RETURN;                                   // 判探头失效
    END_IF;
    IF (rGamma < -0.01) OR (rGamma > 0.0) THEN    // 温度系数应为 -0.002~-0.005
        RETURN;                                   // 系数符号错误
    END_IF;
    rPac := rPstc * (rGhi / 1000.0) * (1.0 + rGamma * (rTcell - 25.0));   // 辐照+温度双修正
    bOk := TRUE;                                  // 有效
    {F} := rPac;                                  // 返回主值
""",
    "0.0 if (rPstc<=0.0 or rGhi<0.0 or rTcell<-40.0 or rTcell>100.0 or rGamma<-0.01 or rGamma>0.0) else rPstc*(rGhi/1000.0)*(1.0+rGamma*(rTcell-25.0))",
)

# ---------------- f35 风电功率曲线 ----------------
f35 = F(
    [("rRho", "REAL", "空气密度 kg/m3"), ("rArea", "REAL", "扫风面积 m2"),
     ("rVel", "REAL", "风速 m/s"), ("rCp", "REAL", "功率系数 ≤0.593")],
    [("rPkw", "REAL", "输出功率 kW"), OK],
    """    rPkw := 0.0;                                  // 功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rRho <= 0.0) OR (rArea <= 0.0) THEN       // 密度/面积非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rVel < 3.0) OR (rVel > 25.0) THEN         // 低于切入/高于切出
        RETURN;                                   // 不发电
    END_IF;
    IF (rCp <= 0.0) OR (rCp > 0.593) THEN         // 超 Betz 极限
        RETURN;                                   // 系数非法
    END_IF;
    rPkw := 0.5 * rRho * rArea * EXPT(rVel, 3.0) * rCp / 1000.0;   // P=½ρAv³Cp
    bOk := TRUE;                                  // 有效
    {F} := rPkw;                                  // 返回主值
""",
    "0.0 if (rRho<=0.0 or rArea<=0.0 or rVel<3.0 or rVel>25.0 or rCp<=0.0 or rCp>0.593) else 0.5*rRho*rArea*rVel**3*rCp/1000.0",
)

# ---------------- f36 水轮机出力 ----------------
f36 = F(
    [("rQ", "REAL", "引用流量 m3/s"), ("rHead", "REAL", "水头 m"),
     ("rEff", "REAL", "综合效率 0~1")],
    [("rPmw", "REAL", "出力 MW"), OK],
    """    rPmw := 0.0;                                  // 出力清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rHead <= 0.0) THEN         // 流量/水头非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN         // 效率越界
        RETURN;                                   // 不得放大
    END_IF;
    rPmw := 9.81 * rQ * rHead * rEff / 1000.0;    // P=9.81QHη (MW)
    bOk := TRUE;                                  // 有效
    {F} := rPmw;                                  // 返回主值
""",
    "0.0 if (rQ<=0.0 or rHead<=0.0 or rEff<=0.0 or rEff>1.0) else 9.81*rQ*rHead*rEff/1000.0",
)

# ---------------- f37 填埋气产气量 ----------------
f37 = F(
    [("rL0", "REAL", "潜在产气量 m3/t"), ("rMass", "REAL", "垃圾累计量 t"),
     ("rK", "REAL", "产气速率常数 1/a"), ("rT", "REAL", "封场年数 a")],
    [("rQgas", "REAL", "当年产气量 m3/a"), OK],
    """    rQgas := 0.0;                                 // 产气量清零
    bOk := FALSE;                                 // 默认无效
    IF (rL0 <= 0.0) OR (rMass <= 0.0) THEN        // 潜势/堆量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rK <= 0.0) OR (rK > 0.5) THEN             // 速率常数越界
        RETURN;                                   // 不得外推
    END_IF;
    IF (rT < 0.0) OR (rT > 60.0) THEN             // 年限越界
        RETURN;                                   // 判数据异常
    END_IF;
    rQgas := rK * rL0 * rMass * EXP(-rK * rT);    // LandGEM 一阶衰减
    bOk := TRUE;                                  // 有效
    {F} := rQgas;                                 // 返回主值
""",
    "0.0 if (rL0<=0.0 or rMass<=0.0 or rK<=0.0 or rK>0.5 or rT<0.0 or rT>60.0) else rK*rL0*rMass*math.exp(-rK*rT)",
)

# ---------------- f38 换热器 LMTD ----------------
f38 = F(
    [("rThi", "REAL", "热侧进口 ℃"), ("rTho", "REAL", "热侧出口 ℃"),
     ("rTci", "REAL", "冷侧进口 ℃"), ("rTco", "REAL", "冷侧出口 ℃")],
    [("rLmtd", "REAL", "对数平均温差 K"), OK],
    """    rLmtd := 0.0;                                 // 温差清零
    bOk := FALSE;                                 // 默认无效
    rD1 := rThi - rTco;                           // 端差一
    rD2 := rTho - rTci;                           // 端差二
    IF (rD1 <= 0.0) OR (rD2 <= 0.0) THEN          // 端差非正：交叉或反传
        RETURN;                                   // 无法换热
    END_IF;
    IF ABS(rD1 - rD2) < 0.1 THEN                  // 两端差近似相等
        rLmtd := (rD1 + rD2) * 0.5;               // 退化为算术平均
    ELSE
        rLmtd := (rD1 - rD2) / LN(rD1 / rD2);     // LMTD=(Δ1-Δ2)/ln(Δ1/Δ2)
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rLmtd;                                 // 返回主值
""",
    "0.0 if ((rThi-rTco)<=0.0 or (rTho-rTci)<=0.0) else (((rThi-rTco)+(rTho-rTci))*0.5 if abs((rThi-rTco)-(rTho-rTci))<0.1 else ((rThi-rTco)-(rTho-rTci))/math.log((rThi-rTco)/(rTho-rTci)))",
    locs=[("rD1", "REAL", "端差一 K"), ("rD2", "REAL", "端差二 K")],
)

# ---------------- f39 冷却塔逼近度 ----------------
f39 = F(
    [("rTout", "REAL", "出水温度 ℃"), ("rTwb", "REAL", "湿球温度 ℃"),
     ("rRange", "REAL", "进出水温差 K"), ("rFlow", "REAL", "循环水量 m3/h")],
    [("rAppr", "REAL", "逼近度 K"), ("rReject", "REAL", "排热量 kW"), OK],
    """    rAppr := 0.0;                                 // 逼近度清零
    rReject := 0.0;                               // 排热量清零
    bOk := FALSE;                                 // 默认无效
    IF (rTout <= rTwb) OR (rRange <= 0.0) THEN    // 逼近度必须为正
        RETURN;                                   // 塔能力不足
    END_IF;
    IF (rFlow <= 0.0) OR (rTwb < -30.0) THEN      // 水量/湿球非法
        RETURN;                                   // 判仪表失效
    END_IF;
    rAppr := rTout - rTwb;                        // 逼近度=出水-湿球
    rReject := 1.163 * rFlow * rRange;            // Q=1.163·G·ΔT (kW)
    bOk := TRUE;                                  // 有效
    {F} := rAppr;                                 // 返回逼近度主值
""",
    "0.0 if (rTout<=rTwb or rRange<=0.0 or rFlow<=0.0 or rTwb<-30.0) else rTout-rTwb",
)

# ---------------- f40 保温层热损失 ----------------
f40 = F(
    [("rTsurf", "REAL", "保温外表面温度 ℃"), ("rTamb", "REAL", "环境温度 ℃"),
     ("rAreaM2", "REAL", "散热面积 m2"), ("rHcoef", "REAL", "表面对流系数 W/(m2·K)")],
    [("rLoss", "REAL", "散热损失 W"), OK],
    """    rLoss := 0.0;                                 // 热损清零
    bOk := FALSE;                                 // 默认无效
    IF (rTsurf < rTamb) THEN                      // 表面低于环境
        RETURN;                                   // 无散热（或冷损，另算）
    END_IF;
    IF (rAreaM2 <= 0.0) OR (rHcoef <= 0.0) THEN   // 面积/系数非正
        RETURN;                                   // 返回零
    END_IF;
    rLoss := rHcoef * rAreaM2 * (rTsurf - rTamb);   // Q=h·A·ΔT
    bOk := TRUE;                                  // 有效
    {F} := rLoss;                                 // 返回主值
""",
    "0.0 if (rTsurf<rTamb or rAreaM2<=0.0 or rHcoef<=0.0) else rHcoef*rAreaM2*(rTsurf-rTamb)",
)

# ---------------- f41 空压机比功率 ----------------
f41 = F(
    [("rKw", "REAL", "输入功率 kW"), ("rFlow", "REAL", "排气量 m3/min"),
     ("rPdis", "REAL", "排气压力 bar")],
    [("rSpec", "REAL", "比功率 kW/(m3/min)"), OK],
    """    rSpec := 0.0;                                 // 比功率清零
    bOk := FALSE;                                 // 默认无效
    IF (rKw <= 0.0) OR (rFlow <= 0.0) THEN        // 功率/气量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rPdis <= 1.0) OR (rPdis > 16.0) THEN      // 压力越界
        RETURN;                                   // 非常规工况
    END_IF;
    rSpec := rKw / rFlow;                         // 比功率=P/Q
    IF rSpec > 12.0 THEN                          // 超 12 判低效
        rSpec := 0.0;                             // 数据不可信
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rSpec;                                 // 返回主值
""",
    "0.0 if (rKw<=0.0 or rFlow<=0.0 or rPdis<=1.0 or rPdis>16.0) else (0.0 if rKw/rFlow>12.0 else rKw/rFlow)",
)

# ---------------- f42 压力容器充气时间 ----------------
f42 = F(
    [("rVolM3", "REAL", "储气罐容积 m3"), ("rP1", "REAL", "初始压力 bar"),
     ("rP2", "REAL", "目标压力 bar"), ("rComp", "REAL", "压缩机排气量 m3/min")],
    [("rTime", "REAL", "充气时间 min"), OK],
    """    rTime := 0.0;                                 // 时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rVolM3 <= 0.0) OR (rComp <= 0.0) THEN     // 容积/气量非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rP2 <= rP1) OR (rP1 < 0.0) THEN           // 压升非正
        RETURN;                                   // 无需充气
    END_IF;
    rTime := rVolM3 * (rP2 - rP1) / rComp;        // 近似等温 t=V·Δp/Q
    bOk := TRUE;                                  // 有效
    {F} := rTime;                                 // 返回主值
""",
    "0.0 if (rVolM3<=0.0 or rComp<=0.0 or rP2<=rP1 or rP1<0.0) else rVolM3*(rP2-rP1)/rComp",
)

# ---------------- f43 回转窑停留时间 ----------------
f43 = F(
    [("rLen", "REAL", "窑长 m"), ("rSlope", "REAL", "斜度 %"), ("rRpm", "REAL", "转速 r/min"),
     ("rDia", "REAL", "内径 m")],
    [("rTau", "REAL", "物料停留时间 min"), OK],
    """    rTau := 0.0;                                  // 停留时间清零
    bOk := FALSE;                                 // 默认无效
    IF (rLen <= 0.0) OR (rDia <= 0.0) THEN        // 几何非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSlope <= 0.0) OR (rRpm <= 0.0) THEN      // 斜度/转速非正
        RETURN;                                   // 物料不动
    END_IF;
    rTau := 1.77 * rLen * SQRT(rSlope) / (rRpm * rDia);   // Sullivan 式 t=1.77·L·√S/(n·D)
    bOk := TRUE;                                  // 有效
    {F} := rTau;                                  // 返回主值
""",
    "0.0 if (rLen<=0.0 or rDia<=0.0 or rSlope<=0.0 or rRpm<=0.0) else 1.77*rLen*rSlope**0.5/(rRpm*rDia)",
)

# ---------------- f44 破碎机处理量 ----------------
f44 = F(
    [("rGape", "REAL", "给料口宽 m"), ("rSet", "REAL", "排料口宽 m"),
     ("rSpeed", "REAL", "偏心轴转速 r/min"), ("rBulk", "REAL", "堆密度 t/m3")],
    [("rCap", "REAL", "处理量 t/h"), OK],
    """    rCap := 0.0;                                  // 处理量清零
    bOk := FALSE;                                 // 默认无效
    IF (rGape <= 0.0) OR (rSet <= 0.0) THEN       // 开口几何非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rSet >= rGape) THEN                       // 排料口不小于给料口
        RETURN;                                   // 无破碎比
    END_IF;
    IF (rSpeed <= 0.0) OR (rBulk <= 0.0) THEN     // 转速/密度非正
        RETURN;                                   // 返回零
    END_IF;
    rCap := 60.0 * rSpeed * (rGape - rSet) * 0.1 * rSet * rBulk;   // 颚破 Q=60n·(开口差)·行程·排料口·ρ（行程取开口差 1/10）
    bOk := TRUE;                                  // 有效
    {F} := rCap;                                  // 返回主值
""",
    "0.0 if (rGape<=0.0 or rSet<=0.0 or rSet>=rGape or rSpeed<=0.0 or rBulk<=0.0) else 60.0*rSpeed*(rGape-rSet)*0.1*rSet*rBulk",
)

# ---------------- f45 筛分效率 ----------------
f45 = F(
    [("rFeedFine", "REAL", "入料中细粒占比 %"), ("rOverFine", "REAL", "筛上物中细粒占比 %"),
     ("rUnderFine", "REAL", "筛下物中细粒占比 %")],
    [("rEff", "REAL", "筛分效率 %"), OK],
    """    rEff := 0.0;                                  // 效率清零
    bOk := FALSE;                                 // 默认无效
    IF (rFeedFine <= 0.0) OR (rFeedFine >= 100.0) THEN   // 入料细粒越界
        RETURN;                                   // 无法计算
    END_IF;
    IF (rOverFine < 0.0) OR (rOverFine >= 100.0) THEN    // 筛上细粒越界
        RETURN;                                   // 采样错误
    END_IF;
    IF (rUnderFine <= 0.0) OR (rUnderFine > 100.0) THEN  // 筛下细粒越界
        RETURN;                                   // 采样错误
    END_IF;
    rEff := (rUnderFine - rFeedFine) / (rUnderFine * (100.0 - rFeedFine)) * 10000.0;   // 效率式
    bOk := TRUE;                                  // 有效
    {F} := rEff;                                  // 返回主值
""",
    "0.0 if (rFeedFine<=0.0 or rFeedFine>=100.0 or rOverFine<0.0 or rOverFine>=100.0 or rUnderFine<=0.0 or rUnderFine>100.0) else (rUnderFine-rFeedFine)/(rUnderFine*(100.0-rFeedFine))*10000.0",
)

# ---------------- f46 旋流器分级粒径 ----------------
f46 = F(
    [("rDia", "REAL", "旋流器直径 cm"), ("rDp", "REAL", "进口压降 kPa"),
     ("rRhoS", "REAL", "固体密度 kg/m3"), ("rRhoL", "REAL", "液体密度 kg/m3")],
    [("rD50", "REAL", "分级粒径 um"), OK],
    """    rD50 := 0.0;                                  // 粒径清零
    bOk := FALSE;                                 // 默认无效
    IF (rDia <= 0.0) OR (rDp <= 0.0) THEN         // 直径/压降非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rRhoS <= rRhoL) THEN                      // 固体不比液体重
        RETURN;                                   // 无分级可能
    END_IF;
    rD50 := 2.84 * rDia * SQRT(rDp) / SQRT(rRhoS - rRhoL);   // 经验式 d50=2.84D√Δp/√(ρs-ρl)
    bOk := TRUE;                                  // 有效
    {F} := rD50;                                  // 返回主值
""",
    "0.0 if (rDia<=0.0 or rDp<=0.0 or rRhoS<=rRhoL) else 2.84*rDia*rDp**0.5/(rRhoS-rRhoL)**0.5",
)

# ---------------- f47 堆垛机作业循环 ----------------
f47 = F(
    [("rLen", "REAL", "行走距离 m"), ("rVx", "REAL", "行走速度 m/s"),
     ("rA", "REAL", "加速度 m/s2"), ("rLiftH", "REAL", "升降高度 m"), ("rVy", "REAL", "升降速度 m/s")],
    [("rCycle", "REAL", "单循环时间 s"), OK],
    """    rCycle := 0.0;                                // 周期清零
    bOk := FALSE;                                 // 默认无效
    IF (rLen <= 0.0) OR (rVx <= 0.0) THEN         // 行程/速度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rA <= 0.0) OR (rLiftH < 0.0) OR (rVy <= 0.0) THEN   // 加速度/升降非法
        RETURN;                                   // 返回零
    END_IF;
    rTx := rVx / rA;                              // 加减速段时长
    rTv := (rLen - rVx * rTx) / rVx;              // 匀速段时长（三角形退化为 0）
    IF rTv < 0.0 THEN                             // 行程短于加速段
        rTv := 0.0;                               // 纯三角形运行
        rTx := SQRT(rLen / rA);                   // 三角形单段时长
        rCycle := 2.0 * rTx + 2.0 * rLiftH / rVy; // 行走三角+升降
    ELSE
        rCycle := 2.0 * (rTx + rTv) + 2.0 * rLiftH / rVy;   // 往返+升降
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rCycle;                                // 返回主值
""",
    "0.0 if (rLen<=0.0 or rVx<=0.0 or rA<=0.0 or rLiftH<0.0 or rVy<=0.0) else (2.0*((rLen/rA)**0.5)+2.0*rLiftH/rVy if (rLen-rVx*(rVx/rA))<0.0 else 2.0*(rVx/rA+(rLen-rVx*(rVx/rA))/rVx)+2.0*rLiftH/rVy)",
    locs=[("rTx", "REAL", "加减速时长 s"), ("rTv", "REAL", "匀速时长 s")],
)


FAMS = dict(f01=f01, f02=f02, f03=f03, f04=f04, f05=f05, f06=f06, f07=f07, f08=f08,
            f09=f09, f10=f10, f11=f11, f12=f12, f13=f13, f14=f14, f15=f15, f16=f16,
            f17=f17, f18=f18, f19=f19, f20=f20, f21=f21, f22=f22, f23=f23, f24=f24,
            f25=f25, f26=f26, f27=f27, f28=f28, f29=f29, f30=f30, f31=f31, f32=f32,
            f33=f33, f34=f34, f35=f35, f36=f36, f37=f37, f38=f38, f39=f39, f40=f40,
            f41=f41, f42=f42, f43=f43, f44=f44, f45=f45, f46=f46, f47=f47)
