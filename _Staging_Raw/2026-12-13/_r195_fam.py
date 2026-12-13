# -*- coding: utf-8 -*-
"""R195 公式族（20 族，全部新语义，起名前已过 GT.collide 三层比对且零命中）。

每族 ins / outs / body(ST) / py(闭式双实现，供 emit 回代) / locs / ret。
约定沿用 _r183_fam：body 每行必带同行 // 注释；除法一律前置零闸；π 写字面量 3.14159265。
"""
import _r183_fam as FM


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "计算有效（FALSE = 输入越界或工况不成立）")

# ================= c01 蒸汽喷射器引射系数 =================
c01 = F(
    [("rHm1", "REAL", "工作蒸汽进口焓 kJ/kg"), ("rHm2", "REAL", "工作蒸汽喷嘴出口焓 kJ/kg"),
     ("rHd", "REAL", "混合排出等熵焓 kJ/kg"), ("rHs", "REAL", "被引射蒸汽进口焓 kJ/kg"),
     ("rEta", "REAL", "喷射器效率 0~1")],
    [("rMu", "REAL", "引射系数 kg 吸入/kg 工作"), ("rRatio", "REAL", "吸入占排出质量分数 %"), OK],
    """    rMu := 0.0;                                 // 引射系数默认清零
    rRatio := 0.0;                              // 吸入占比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 效率必须落在 0~1
        RETURN;                                 // 越界直接出口
    END_IF;
    IF rHm1 <= rHm2 THEN                        // 工作蒸汽无可用焓降
        RETURN;                                 // 判为无效工况
    END_IF;
    IF rHd <= rHs THEN                          // 压缩段无焓升
        RETURN;                                 // 判为无效工况
    END_IF;
    rMu := rEta * SQRT((rHm1 - rHm2) / (rHd - rHs));   // 引射系数按两侧焓差比开方
    rRatio := rMu / (1.0 + rMu) * 100.0;        // 吸入蒸汽在排出混合汽中的质量份额
    bOk := TRUE;                                // 计算有效
    {F} := rMu;                                 // 返回主值：引射系数
""",
    "0.0 if (rEta<=0.0 or rEta>1.0 or rHm1<=rHm2 or rHd<=rHs) else rEta*math.sqrt((rHm1-rHm2)/(rHd-rHs))",
)

# ================= c02 分子筛再生加热时间 =================
c02 = F(
    [("rMzeo", "REAL", "分子筛装填量 kg"), ("rCpz", "REAL", "分子筛比热 kJ/(kg·K)"),
     ("rT0", "REAL", "再生前床温 C"), ("rTreg", "REAL", "再生目标床温 C"),
     ("rMads", "REAL", "本周期吸附水量 kg"), ("rHdes", "REAL", "脱附热 kJ/kg 水"),
     ("rP", "REAL", "再生气加热功率 kW"), ("rEta", "REAL", "加热热效率 0~1")],
    [("rTime", "REAL", "再生加热时间 h"), ("rQtot", "REAL", "所需总热量 kJ"), OK],
    """    rTime := 0.0;                               // 时间默认清零
    rQtot := 0.0;                               // 热量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rP <= 0.0) OR (rEta <= 0.0) THEN        // 功率与效率须为正
        RETURN;                                 // 无热源出口
    END_IF;
    IF (rTreg <= rT0) OR (rMzeo <= 0.0) THEN    // 目标温度须高于起始温度
        RETURN;                                 // 工况不成立
    END_IF;
    IF rMads < 0.0 THEN                         // 吸附水量不可为负
        RETURN;                                 // 数据异常出口
    END_IF;
    rQtot := rMzeo * rCpz * (rTreg - rT0) + rMads * rHdes;   // 床层显热 + 脱附潜热
    rTime := rQtot / (rP * 3600.0 * rEta);      // 折算为小时
    bOk := TRUE;                                // 计算有效
    {F} := rTime;                               // 返回主值：加热时间
""",
    "0.0 if (rP<=0.0 or rEta<=0.0 or rTreg<=rT0 or rMzeo<=0.0 or rMads<0.0) else (rMzeo*rCpz*(rTreg-rT0)+rMads*rHdes)/(rP*3600.0*rEta)",
)

# ================= c03 回转窑填充率与窑内物料存量 =================
c03 = F(
    [("rQm", "REAL", "喂料量 t/h"), ("rRho", "REAL", "物料堆积密度 t/m3"),
     ("rD", "REAL", "窑内径 m"), ("rVax", "REAL", "物料轴向速度 m/min"),
     ("rL", "REAL", "窑长 m")],
    [("rPhi", "REAL", "物料填充率 %"), ("rHold", "REAL", "窑内物料存量 t"), OK],
    """    rPhi := 0.0;                                // 填充率默认清零
    rHold := 0.0;                               // 物料存量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRho <= 0.0) OR (rD <= 0.0) THEN        // 密度与内径须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rVax <= 0.0) OR (rL <= 0.0) THEN        // 料速与窑长须为正
        RETURN;                                 // 出口
    END_IF;
    rA := 3.14159265 * rD * rD / 4.0;           // 窑内截面积 m2
    rPhi := (rQm / rRho) / (rA * rVax * 60.0) * 100.0;   // 体积流 / 通过能力
    rHold := rPhi / 100.0 * rA * rL * rRho;     // 占用体积乘密度得窑内滞留料量
    bOk := TRUE;                                // 计算有效
    {F} := rPhi;                                // 返回主值：填充率
""",
    "0.0 if (rRho<=0.0 or rD<=0.0 or rVax<=0.0 or rL<=0.0) else ((rQm/rRho)/((3.14159265*rD*rD/4.0)*rVax*60.0)*100.0)",
    locs=[("rA", "REAL", "窑内截面积 m2")],
)

# ================= c04 冷库蒸发器除霜周期 =================
c04 = F(
    [("rQair", "REAL", "蒸发器送风量 m3/h"), ("rRhog", "REAL", "空气密度 kg/m3"),
     ("rDin", "REAL", "进风含湿量 g/kg"), ("rDout", "REAL", "出风含湿量 g/kg"),
     ("rAev", "REAL", "蒸发器换热面积 m2"), ("rRhof", "REAL", "霜层密度 kg/m3"),
     ("rDmax", "REAL", "允许霜层厚度 mm")],
    [("rInterval", "REAL", "除霜间隔 h"), ("rRate", "REAL", "结霜速率 kg/h"), OK],
    """    rInterval := 0.0;                           // 除霜间隔默认清零
    rRate := 0.0;                               // 结霜速率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQair <= 0.0) OR (rRhog <= 0.0) THEN    // 风量与密度须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rAev <= 0.0) OR (rRhof <= 0.0) OR (rDmax <= 0.0) THEN   // 面积/密度/厚度须为正
        RETURN;                                 // 出口
    END_IF;
    IF rDin <= rDout THEN                       // 含湿量不降则无析湿（视为测量异常）
        RETURN;                                 // 出口
    END_IF;
    rMf := rQair / 3600.0 * rRhog * (rDin - rDout) / 1000.0;   // 析湿率 kg/s
    rRate := rMf * 3600.0;                      // 结霜速率 kg/h
    rInterval := (rDmax / 1000.0) * rRhof * rAev / rMf / 3600.0;   // 达到限厚所需小时
    bOk := TRUE;                                // 计算有效
    {F} := rInterval;                           // 返回主值：除霜间隔
""",
    "0.0 if (rQair<=0.0 or rRhog<=0.0 or rAev<=0.0 or rRhof<=0.0 or rDmax<=0.0 or rDin<=rDout) else ((rDmax/1000.0)*rRhof*rAev/(rQair/3600.0*rRhog*(rDin-rDout)/1000.0)/3600.0)",
    locs=[("rMf", "REAL", "析湿率 kg/s")],
)

# ================= c05 旋风除尘器分割粒径 =================
c05 = F(
    [("rMu", "REAL", "气体动力黏度 Pa·s"), ("rB", "REAL", "进气口宽度 m"),
     ("rN", "REAL", "气流旋转圈数"), ("rVin", "REAL", "进气速度 m/s"),
     ("rRhop", "REAL", "颗粒密度 kg/m3"), ("rRhog", "REAL", "气体密度 kg/m3")],
    [("rD50", "REAL", "分割粒径 um"), OK],
    """    rD50 := 0.0;                                // 分割粒径默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMu <= 0.0) OR (rB <= 0.0) THEN         // 黏度与口宽须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rN <= 0.0) OR (rVin <= 0.0) THEN        // 圈数与气速须为正
        RETURN;                                 // 出口
    END_IF;
    IF rRhop <= rRhog THEN                      // 颗粒不比气体重则无法分离
        RETURN;                                 // 出口
    END_IF;
    rD50 := SQRT(9.0 * rMu * rB / (2.0 * 3.14159265 * rN * rVin * (rRhop - rRhog))) * 1.0E6;   // Lapple 式，m 转 um
    bOk := TRUE;                                // 计算有效
    {F} := rD50;                                // 返回主值
""",
    "0.0 if (rMu<=0.0 or rB<=0.0 or rN<=0.0 or rVin<=0.0 or rRhop<=rRhog) else math.sqrt(9.0*rMu*rB/(2.0*3.14159265*rN*rVin*(rRhop-rRhog)))*1.0e6",
)

# ================= c06 泵变频调速静态扬程占比与节能上限 =================
c06 = F(
    [("rH0", "REAL", "设计工况扬程 m"), ("rHst", "REAL", "系统静扬程 m")],
    [("rShare", "REAL", "静扬程占比 %"), ("rSmin", "REAL", "可降最低转速比 %"),
     ("rPsave", "REAL", "最低转速下轴功率降幅 %"), OK],
    """    rShare := 0.0;                              // 占比默认清零
    rSmin := 0.0;                               // 最低转速比默认清零
    rPsave := 0.0;                              // 节能率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rH0 <= 0.0 THEN                          // 设计扬程须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rHst < 0.0) OR (rHst >= rH0) THEN       // 静扬程不可为负且须低于设计扬程
        RETURN;                                 // 工况不成立
    END_IF;
    rLam := rHst / rH0;                         // 静扬程占比无量纲
    rShare := rLam * 100.0;                     // 折成百分数输出
    rSmin := SQRT(rLam) * 100.0;                // 相似定律：扬程∝转速平方，故最低转速比为其平方根
    rPsave := (1.0 - rLam * SQRT(rLam)) * 100.0;   // 功率∝转速立方，得最低转速下节电上限
    bOk := TRUE;                                // 计算有效
    {F} := rShare;                              // 返回主值：静扬程占比
""",
    "0.0 if (rH0<=0.0 or rHst<0.0 or rHst>=rH0) else (rHst/rH0*100.0)",
    locs=[("rLam", "REAL", "静扬程占比 无量纲")],
)

# ================= c07 锅炉排烟热损失（反平衡 q2） =================
c07 = F(
    [("rVfg", "REAL", "单位燃料烟气容积 Nm3/kg"), ("rCpg", "REAL", "烟气平均比热 kJ/(Nm3·K)"),
     ("rTg", "REAL", "排烟温度 C"), ("rTa", "REAL", "基准冷风温度 C"),
     ("rQnet", "REAL", "燃料低位热值 kJ/kg")],
    [("rQ2", "REAL", "排烟热损失 %"), ("rHgas", "REAL", "排烟显热 kJ/kg"), OK],
    """    rQ2 := 0.0;                                 // 排烟损失默认清零
    rHgas := 0.0;                               // 排烟显热默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rVfg <= 0.0) OR (rCpg <= 0.0) THEN      // 烟气量与比热须为正
        RETURN;                                 // 出口
    END_IF;
    IF rQnet <= 0.0 THEN                        // 热值须为正
        RETURN;                                 // 出口
    END_IF;
    IF rTg <= rTa THEN                          // 排烟不高于冷风则无此项损失
        RETURN;                                 // 工况不成立
    END_IF;
    rHgas := rVfg * rCpg * (rTg - rTa);         // 排烟带走显热 kJ/kg 燃料
    rQ2 := rHgas / rQnet * 100.0;               // 折成占输入热量百分比
    bOk := TRUE;                                // 计算有效
    {F} := rQ2;                                 // 返回主值：q2
""",
    "0.0 if (rVfg<=0.0 or rCpg<=0.0 or rQnet<=0.0 or rTg<=rTa) else (rVfg*rCpg*(rTg-rTa)/rQnet*100.0)",
)

# ================= c08 闪速熔炼冰铜品位 =================
c08 = F(
    [("rMass", "REAL", "精矿干基处理量 t/h"), ("rCuPct", "REAL", "精矿含铜 %"),
     ("rFePct", "REAL", "精矿含铁 %"), ("rFtoM", "REAL", "铁入冰铜分配比 0~1")],
    [("rGrade", "REAL", "冰铜品位 %Cu"), ("rMatte", "REAL", "冰铜产出率 t/h"), OK],
    """    rGrade := 0.0;                              // 品位默认清零
    rMatte := 0.0;                              // 冰铜量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMass <= 0.0) OR (rCuPct <= 0.0) THEN   // 处理量与含铜须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rFePct < 0.0) OR (rFtoM < 0.0) OR (rFtoM > 1.0) THEN   // 含铁与分配比须合法
        RETURN;                                 // 出口
    END_IF;
    rCu := rMass * rCuPct / 100.0;              // 入炉铜量 t/h
    rFem := rMass * rFePct / 100.0 * rFtoM;     // 进入冰铜的铁量 t/h
    rMatte := rCu * 1.2523 + rFem * 1.5740;     // 按 Cu2S / FeS 化学计量折算冰铜质量
    IF rMatte <= 0.0 THEN                       // 冰铜量非正
        RETURN;                                 // 出口
    END_IF;
    rGrade := rCu / rMatte * 100.0;             // 铜占冰铜质量分数
    bOk := TRUE;                                // 计算有效
    {F} := rGrade;                              // 返回主值：冰铜品位
""",
    "0.0 if (rMass<=0.0 or rCuPct<=0.0 or rFePct<0.0 or rFtoM<0.0 or rFtoM>1.0) else ((rMass*rCuPct/100.0)/((rMass*rCuPct/100.0)*1.2523+(rMass*rFePct/100.0*rFtoM)*1.5740)*100.0)",
    locs=[("rCu", "REAL", "入炉铜量 t/h"), ("rFem", "REAL", "入冰铜铁量 t/h")],
)

# ================= c09 斗式提升机轴功率 =================
c09 = F(
    [("rQm", "REAL", "输送量 t/h"), ("rH", "REAL", "提升高度 m"),
     ("rEta", "REAL", "传动效率 0~1"), ("rP0", "REAL", "空载运行功率 kW")],
    [("rShaft", "REAL", "轴功率 kW"), ("rUnit", "REAL", "单位电耗 kWh/t"), OK],
    """    rShaft := 0.0;                              // 轴功率默认清零
    rUnit := 0.0;                               // 单位电耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQm <= 0.0) OR (rH <= 0.0) THEN         // 输送量与高度须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 效率须在 0~1
        RETURN;                                 // 出口
    END_IF;
    IF rP0 < 0.0 THEN                           // 空载功率不可为负
        RETURN;                                 // 出口
    END_IF;
    rShaft := rQm * rH * 9.81 / (3600.0 * rEta) + rP0;   // 提升功 + 空载损耗
    rUnit := rShaft / rQm;                      // kW 除 t/h 即 kWh/t
    bOk := TRUE;                                // 计算有效
    {F} := rShaft;                              // 返回主值：轴功率
""",
    "0.0 if (rQm<=0.0 or rH<=0.0 or rEta<=0.0 or rEta>1.0 or rP0<0.0) else (rQm*rH*9.81/(3600.0*rEta)+rP0)",
)

# ================= c10 冷却塔风吹损失与补水率 =================
c10 = F(
    [("rQ", "REAL", "循环水量 m3/h"), ("rDt", "REAL", "进出水温差 K"),
     ("rDrift", "REAL", "飘滴损失率 %"), ("rCoC", "REAL", "浓缩倍数")],
    [("rEvap", "REAL", "蒸发损失 m3/h"), ("rDriftL", "REAL", "风吹损失 m3/h"),
     ("rMakeup", "REAL", "总补水量 m3/h"), OK],
    """    rEvap := 0.0;                               // 蒸发损失默认清零
    rDriftL := 0.0;                             // 风吹损失默认清零
    rMakeup := 0.0;                             // 补水量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rDt <= 0.0) THEN         // 水量与温差须为正
        RETURN;                                 // 出口
    END_IF;
    IF rCoC <= 1.0 THEN                         // 浓缩倍数须大于 1
        RETURN;                                 // 出口
    END_IF;
    IF (rDrift < 0.0) OR (rDrift > 5.0) THEN    // 飘滴率超出工程合理范围
        RETURN;                                 // 出口
    END_IF;
    rEvap := rQ * 4.186 * rDt / 2400.0;         // 按汽化潜热 2400 kJ/kg 折算
    rDriftL := rQ * rDrift / 100.0;             // 风吹损失按循环水量比例
    rBlow := rEvap / (rCoC - 1.0);              // 排污量维持盐平衡
    rMakeup := rEvap + rDriftL + rBlow;         // 三项之和即补水
    bOk := TRUE;                                // 计算有效
    {F} := rMakeup;                             // 返回主值：补水量
""",
    "0.0 if (rQ<=0.0 or rDt<=0.0 or rCoC<=1.0 or rDrift<0.0 or rDrift>5.0) else (rQ*4.186*rDt/2400.0 + rQ*rDrift/100.0 + (rQ*4.186*rDt/2400.0)/(rCoC-1.0))",
    locs=[("rBlow", "REAL", "排污量 m3/h")],
)

# ================= c11 电除尘器比集尘面积（Deutsch） =================
c11 = F(
    [("rEta", "REAL", "目标除尘效率 %"), ("rW", "REAL", "有效驱进速度 m/s"),
     ("rQ", "REAL", "处理烟气量 m3/h")],
    [("rSca", "REAL", "比集尘面积 s/m"), ("rArea", "REAL", "所需集尘面积 m2"), OK],
    """    rSca := 0.0;                                // 比集尘面积默认清零
    rArea := 0.0;                               // 集尘面积默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rW <= 0.0) OR (rQ <= 0.0) THEN          // 驱进速度与烟气量须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta >= 100.0) THEN    // 效率须在 0~100 开区间
        RETURN;                                 // 出口
    END_IF;
    rK := 1.0 - rEta / 100.0;                   // 穿透率
    IF rK <= 0.0 THEN                           // 穿透率非正无解
        RETURN;                                 // 出口
    END_IF;
    rSca := (0.0 - LN(rK)) / rW;                // Deutsch 式反解 -ln(穿透率)/w
    rArea := rSca * rQ / 3600.0;                // 面积 = 比集尘面积 × 体积流量
    bOk := TRUE;                                // 计算有效
    {F} := rSca;                                // 返回主值：比集尘面积
""",
    "0.0 if (rW<=0.0 or rQ<=0.0 or rEta<=0.0 or rEta>=100.0) else ((0.0-math.log(1.0-rEta/100.0))/rW)",
    locs=[("rK", "REAL", "穿透率 无量纲")],
)

# ================= c12 煤气柜密封油消耗 =================
c12 = F(
    [("rDh", "REAL", "单次行程柜位变化 m"), ("rPerim", "REAL", "柜体周长 m"),
     ("rFilm", "REAL", "侧板挂壁油膜厚度 um"), ("rCycles", "REAL", "每日升降次数"),
     ("rLeak", "REAL", "静置渗漏 L/h")],
    [("rRate", "REAL", "密封油消耗 L/h"), ("rDaily", "REAL", "日消耗 L/d"), OK],
    """    rRate := 0.0;                               // 小时消耗默认清零
    rDaily := 0.0;                              // 日消耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rPerim <= 0.0) OR (rFilm <= 0.0) THEN   // 周长与膜厚须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rDh < 0.0) OR (rCycles < 0.0) OR (rLeak < 0.0) THEN   // 行程/次数/渗漏不可为负
        RETURN;                                 // 出口
    END_IF;
    rDaily := rDh * rPerim * rFilm * 1.0E-3 * rCycles + rLeak * 24.0;   // 挂壁带走量折升 + 渗漏
    rRate := rDaily / 24.0;                     // 折小时均值
    bOk := TRUE;                                // 计算有效
    {F} := rRate;                               // 返回主值：小时消耗
""",
    "0.0 if (rPerim<=0.0 or rFilm<=0.0 or rDh<0.0 or rCycles<0.0 or rLeak<0.0) else ((rDh*rPerim*rFilm*1.0e-3*rCycles+rLeak*24.0)/24.0)",
)

# ================= c13 浆体管道临界（不淤）流速 =================
c13 = F(
    [("rFl", "REAL", "Durand 系数（按粒径选取）"), ("rD", "REAL", "管径 m"),
     ("rS", "REAL", "固体相对密度（对水）")],
    [("rVc", "REAL", "临界流速 m/s"), ("rFlow", "REAL", "对应最小输送流量 m3/h"), OK],
    """    rVc := 0.0;                                 // 临界流速默认清零
    rFlow := 0.0;                               // 最小流量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFl <= 0.0) OR (rD <= 0.0) THEN         // 系数与管径须为正
        RETURN;                                 // 出口
    END_IF;
    IF rS <= 1.0 THEN                           // 固体密度须大于水
        RETURN;                                 // 出口
    END_IF;
    rVc := rFl * SQRT(2.0 * 9.81 * rD * (rS - 1.0));   // Durand 不淤流速
    rFlow := rVc * 3.14159265 * rD * rD / 4.0 * 3600.0;   // 按满管折算流量
    bOk := TRUE;                                // 计算有效
    {F} := rVc;                                 // 返回主值：临界流速
""",
    "0.0 if (rFl<=0.0 or rD<=0.0 or rS<=1.0) else (rFl*math.sqrt(2.0*9.81*rD*(rS-1.0)))",
)

# ================= c14 中频感应炉熔炼功率 =================
c14 = F(
    [("rMass", "REAL", "每炉装料量 kg"), ("rCp", "REAL", "金属比热 kJ/(kg·K)"),
     ("rT0", "REAL", "装料温度 C"), ("rTm", "REAL", "出炉温度 C"),
     ("rLat", "REAL", "熔化潜热 kJ/kg"), ("rTime", "REAL", "要求熔化时间 h"),
     ("rEta", "REAL", "电热效率 0~1")],
    [("rPower", "REAL", "所需电源功率 kW"), ("rUnit", "REAL", "单位电耗 kWh/t"), OK],
    """    rPower := 0.0;                              // 功率默认清零
    rUnit := 0.0;                               // 单位电耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMass <= 0.0) OR (rTime <= 0.0) THEN    // 装料量与时间须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 效率须在 0~1
        RETURN;                                 // 出口
    END_IF;
    IF (rCp <= 0.0) OR (rTm <= rT0) OR (rLat < 0.0) THEN   // 比热/温差/潜热须合法
        RETURN;                                 // 出口
    END_IF;
    rQ := rMass * (rCp * (rTm - rT0) + rLat);   // 升温显热 + 熔化潜热 kJ
    rPower := rQ / (rTime * 3600.0) / rEta;     // 折算电功率
    rUnit := rPower * rTime / rMass * 1000.0;   // kWh/t 单位电耗
    bOk := TRUE;                                // 计算有效
    {F} := rPower;                              // 返回主值：电源功率
""",
    "0.0 if (rMass<=0.0 or rTime<=0.0 or rEta<=0.0 or rEta>1.0 or rCp<=0.0 or rTm<=rT0 or rLat<0.0) else (rMass*(rCp*(rTm-rT0)+rLat)/(rTime*3600.0)/rEta)",
    locs=[("rQ", "REAL", "所需总热 kJ")],
)

# ---------------- D 路径（自研 original-author）----------------

# ================= d01 增益调度二维双线性插值 =================
d01 = F(
    [("rX", "REAL", "调度变量一当前值"), ("rX1", "REAL", "断点一 下"), ("rX2", "REAL", "断点一 上"),
     ("rY", "REAL", "调度变量二当前值"), ("rY1", "REAL", "断点二 下"), ("rY2", "REAL", "断点二 上"),
     ("rK11", "REAL", "左下角增益"), ("rK21", "REAL", "右下角增益"),
     ("rK12", "REAL", "左上角增益"), ("rK22", "REAL", "右上角增益")],
    [("rK", "REAL", "插值后增益"), ("rFx", "REAL", "变量一归一化位置"),
     ("rFy", "REAL", "变量二归一化位置"), OK],
    """    rK := 0.0;                                  // 增益默认清零
    rFx := 0.0;                                 // 归一化位置默认清零
    rFy := 0.0;                                 // 归一化位置默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rX2 <= rX1) OR (rY2 <= rY1) THEN        // 断点必须单调递增
        RETURN;                                 // 表结构非法出口
    END_IF;
    rFx := (rX - rX1) / (rX2 - rX1);            // 变量一归一化位置
    rFy := (rY - rY1) / (rY2 - rY1);            // 变量二归一化位置
    IF rFx < 0.0 THEN                           // 越下表外
        rFx := 0.0;                             // 钳到 0 侧断点
    END_IF;
    IF rFx > 1.0 THEN                           // 越上表外
        rFx := 1.0;                             // 钳到 1 侧断点
    END_IF;
    IF rFy < 0.0 THEN                           // 越下表外
        rFy := 0.0;                             // 钳到 0 侧断点
    END_IF;
    IF rFy > 1.0 THEN                           // 越上表外
        rFy := 1.0;                             // 钳到 1 侧断点
    END_IF;
    rK := rK11 * (1.0 - rFx) * (1.0 - rFy) + rK21 * rFx * (1.0 - rFy);   // 下边两角加权
    rK := rK + rK12 * (1.0 - rFx) * rFy + rK22 * rFx * rFy;              // 累加上边两角加权
    bOk := TRUE;                                // 计算有效
    {F} := rK;                                  // 返回主值：插值增益
""",
    "0.0 if (rX2<=rX1 or rY2<=rY1) else (rK11*(1.0-min(max((rX-rX1)/(rX2-rX1),0.0),1.0))*(1.0-min(max((rY-rY1)/(rY2-rY1),0.0),1.0))+rK21*min(max((rX-rX1)/(rX2-rX1),0.0),1.0)*(1.0-min(max((rY-rY1)/(rY2-rY1),0.0),1.0))+rK12*(1.0-min(max((rX-rX1)/(rX2-rX1),0.0),1.0))*min(max((rY-rY1)/(rY2-rY1),0.0),1.0)+rK22*min(max((rX-rX1)/(rX2-rX1),0.0),1.0)*min(max((rY-rY1)/(rY2-rY1),0.0),1.0))",
)

# ================= d02 批序号滑窗去重 =================
d02 = F(
    [("iSeq", "DINT", "本次收到的批序号"), ("iLast", "DINT", "已接受的最大序号"),
     ("iWin", "DINT", "允许的乱序窗口宽度"), ("bSeen", "BOOL", "窗内该序号是否已处理过")],
    [("bAccept", "BOOL", "是否接受本条"), ("iNewLast", "DINT", "更新后的最大序号"),
     ("iGap", "DINT", "与最大序号的距离"), OK],
    """    bAccept := FALSE;                           // 默认拒收
    iNewLast := iLast;                          // 最大序号默认保持
    iGap := 0;                                  // 距离默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iWin > 0 THEN                            // 窗口宽度须为正
        bOk := TRUE;                            // 参数合法
        IF iSeq > iLast THEN                    // 严格更大即新序号
            iNewLast := iSeq;                   // 推进最大序号
            iGap := iSeq - iLast;               // 记录跳跃距离
            bAccept := TRUE;                    // 接受该条
        ELSE
            iGap := iLast - iSeq;               // 落后距离
            IF iGap < iWin THEN                 // 落在窗口内
                IF NOT bSeen THEN               // 且未处理过
                    bAccept := TRUE;            // 乱序到达，接受
                END_IF;
            END_IF;
        END_IF;
    END_IF;
    {F} := bAccept;                             // 返回主值：是否接受
""",
    "False if (iWin<=0) else (True if iSeq>iLast else (False if (iLast-iSeq)>=iWin else (False if bSeen else True)))",
    ret="BOOL",
)

# ================= d03 安全仪表检验覆盖缺口 =================
d03 = F(
    [("rLdu", "REAL", "危险未检出失效率 /h"), ("rDc", "REAL", "自动诊断覆盖率 0~1"),
     ("rPtc", "REAL", "人工检验覆盖率 0~1"), ("rT", "REAL", "检验间隔 h")],
    [("rPfd", "REAL", "平均要求时失效概率 PFDavg"), ("rGap", "REAL", "未覆盖失效率占比 %"), OK],
    """    rPfd := 0.0;                                // PFD 默认清零
    rGap := 0.0;                                // 覆盖缺口默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rLdu <= 0.0) OR (rT <= 0.0) THEN        // 失效率与间隔须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rDc < 0.0) OR (rDc >= 1.0) THEN         // 诊断覆盖率须在 0~1 开区间
        RETURN;                                 // 出口
    END_IF;
    IF (rPtc < 0.0) OR (rPtc >= 1.0) THEN       // 检验覆盖率须在 0~1 开区间
        RETURN;                                 // 出口
    END_IF;
    rEff := rLdu * (1.0 - rDc) * (1.0 - rPtc);  // 两层均未覆盖的残余失效率
    rPfd := rEff * rT / 2.0;                    // 线性近似 PFDavg
    rGap := (1.0 - rDc) * (1.0 - rPtc) * 100.0; // 覆盖缺口百分比
    bOk := TRUE;                                // 计算有效
    {F} := rPfd;                                // 返回主值：PFDavg
""",
    "0.0 if (rLdu<=0.0 or rT<=0.0 or rDc<0.0 or rDc>=1.0 or rPtc<0.0 or rPtc>=1.0) else ((rLdu*(1.0-rDc)*(1.0-rPtc))*rT/2.0)",
    locs=[("rEff", "REAL", "残余失效率 /h")],
)

# ================= d04 报警洪水抑制窗口 =================
d04 = F(
    [("iN", "DINT", "洪峰期报警条数"), ("rWin", "REAL", "洪峰持续时长 min"),
     ("rTau", "REAL", "工艺过程时间常数 s"), ("rK", "REAL", "抑制倍数（过程时间常数的倍数）")],
    [("rSupp", "REAL", "建议抑制窗口 s"), ("rRate", "REAL", "洪峰期报警率 次/min"),
     ("rSaved", "REAL", "抑制期可屏蔽条数"), OK],
    """    rSupp := 0.0;                               // 抑制窗口默认清零
    rRate := 0.0;                               // 报警率默认清零
    rSaved := 0.0;                              // 可屏蔽条数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (iN <= 0) OR (rWin <= 0.0) THEN          // 条数与时长须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rTau <= 0.0) OR (rK <= 0.0) THEN        // 时间常数与倍数须为正
        RETURN;                                 // 出口
    END_IF;
    rRate := iN / rWin;                         // 洪峰期报警率 次/min
    rSupp := rK * rTau;                         // 按过程时间常数倍数定抑制窗口
    rSaved := (iN / (rWin * 60.0)) * rSupp;     // 抑制期内按洪峰率估可屏蔽条数
    bOk := TRUE;                                // 计算有效
    {F} := rSupp;                               // 返回主值：抑制窗口
""",
    "0.0 if (iN<=0 or rWin<=0.0 or rTau<=0.0 or rK<=0.0) else (rK*rTau)",
)

# ================= d05 多圈绝对值编码器回绕累计 =================
d05 = F(
    [("diRaw", "DINT", "本周期硬件圈数读数"), ("diPrev", "DINT", "上周期硬件圈数读数"),
     ("diSpan", "DINT", "圈数计数满量程（2 的幂）"), ("diAcc", "DINT", "上周期累计圈数")],
    [("diAccO", "DINT", "更新后的累计圈数"), ("diDelta", "DINT", "本周期增量（含回绕修正）"),
     ("bWrap", "BOOL", "本周期是否发生回绕"), OK],
    """    diAccO := diAcc;                            // 累计值默认保持
    diDelta := 0;                               // 增量默认清零
    bWrap := FALSE;                             // 回绕标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF diSpan <= 0 THEN                         // 量程须为正
        RETURN;                                 // 出口
    END_IF;
    diDelta := diRaw - diPrev;                  // 原始差值
    IF diDelta > (diSpan / 2) THEN              // 正向跳变过半量程即判回绕
        diDelta := diDelta - diSpan;            // 扣除一整圈量程
        bWrap := TRUE;                          // 置回绕标志
    END_IF;
    IF diDelta < (0 - diSpan / 2) THEN          // 负向跳变过半量程即判回绕
        diDelta := diDelta + diSpan;            // 补回一整圈量程
        bWrap := TRUE;                          // 置回绕标志
    END_IF;
    diAccO := diAcc + diDelta;                  // 累加修正后增量
    bOk := TRUE;                                // 计算有效
    {F} := diAccO;                              // 返回主值：累计圈数
""",
    "diAcc + ((diRaw-diPrev)-diSpan if (diRaw-diPrev)>(diSpan/2) else (((diRaw-diPrev)+diSpan) if (diRaw-diPrev)<(0-diSpan/2) else (diRaw-diPrev)))",
    ret="DINT",
)

# ================= d06 阀门粘滞描述函数极限环幅值 =================
d06 = F(
    [("rS", "REAL", "粘滞行程量 %阀位"), ("rKc", "REAL", "回路临界增益（无量纲）")],
    [("rAmp", "REAL", "极限环阀位振幅 %"), ("rN", "REAL", "粘滞环节等效增益"), OK],
    """    rAmp := 0.0;                                // 振幅默认清零
    rN := 0.0;                                  // 等效增益默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rS <= 0.0 THEN                           // 粘滞量须为正
        RETURN;                                 // 出口
    END_IF;
    IF rKc <= 1.0 THEN                          // 临界增益须大于 1 才有交点
        RETURN;                                 // 出口
    END_IF;
    rAmp := (2.0 / 3.14159265) * rS / (1.0 - 1.0 / rKc);   // 描述函数法反解极限环幅值
    IF rAmp <= 0.0 THEN                         // 解得幅值非正
        RETURN;                                 // 出口
    END_IF;
    rN := 1.0 - (2.0 / 3.14159265) * rS / rAmp; // 该幅值下粘滞环节等效增益
    bOk := TRUE;                                // 计算有效
    {F} := rAmp;                                // 返回主值：振幅
""",
    "0.0 if (rS<=0.0 or rKc<=1.0) else ((2.0/3.14159265)*rS/(1.0-1.0/rKc))",
)

FAMS_LOCAL = dict(c01=c01, c02=c02, c03=c03, c04=c04, c05=c05, c06=c06, c07=c07,
                  c08=c08, c09=c09, c10=c10, c11=c11, c12=c12, c13=c13, c14=c14,
                  d01=d01, d02=d02, d03=d03, d04=d04, d05=d05, d06=d06)
FM.FAMS.update(FAMS_LOCAL)
