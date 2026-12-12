# -*- coding: utf-8 -*-
"""R189 C 段：虚拟场景 14 件。族全部为本轮新写（此前 126 族均未含），
域选在未饱和的：甲醇/水电/生物质/填埋气/微网/PCB/热处理/复合材料/吹塑/分拣/核电/焦化/球团/轧制。
ST 体与 py 闭式同构，验收向量由 _r180_lib.emit 的 py 侧独立回代，禁手写。
"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- c18901 甲醇合成回路惰性气排放率（稳态惰性气平衡：Fp = Ff·x_f/x_lim）
FM.FAMS["m01"] = dict(
    ins=[('rXfeed', 'REAL', '新鲜气惰性气体积分数 %'), ('rXlimit', 'REAL', '回路允许惰性气上限 %'),
         ('rFfeed', 'REAL', '新鲜气流量 Nm3/h')],
    outs=[('rFpurge', 'REAL', '需排放弛放气流量 Nm3/h'), ('rRatio', 'REAL', '排放率 %'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rFpurge := 0.0;                              // 排放量清零
    rRatio := 0.0;                               // 排放率清零
    bOk := FALSE;                                // 默认无效
    IF rFfeed <= 0.0 THEN                        // 新鲜气流量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rXlimit <= 0.0 THEN                       // 上限非正
        RETURN;                                  // 无判据可用
    END_IF;
    IF rXfeed < 0.0 THEN                         // 组分负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rXfeed >= rXlimit THEN                    // 入料已超限
        rFpurge := rFfeed;                       // 必须全量弛放
    ELSE
        rFpurge := rFfeed * rXfeed / rXlimit;    // Fp=Ff·x_f/x_lim
    END_IF;
    rRatio := rFpurge / rFfeed * 100.0;          // 排放率 %
    bOk := TRUE;                                 // 有效
    {F} := rFpurge;                              // 返回主值
""",
    py="0.0 if (rFfeed<=0.0 or rXlimit<=0.0 or rXfeed<0.0) else (rFfeed if rXfeed>=rXlimit else rFfeed*rXfeed/rXlimit)",
    ret="REAL",
)

# ---- c18902 水轮机比转速 ns = n·√P / H^1.25（公制，P kW，H m）
FM.FAMS["m02"] = dict(
    ins=[('rN', 'REAL', '额定转速 r/min'), ('rP', 'REAL', '出力 kW'), ('rH', 'REAL', '有效水头 m')],
    outs=[('rNs', 'REAL', '比转速 m·kW'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rNs := 0.0;                                  // 比转速清零
    bOk := FALSE;                                // 默认无效
    IF (rN <= 0.0) OR (rP <= 0.0) OR (rH <= 0.0) THEN   // 三项任一非正
        RETURN;                                  // 参数非法
    END_IF;
    rNs := rN * SQRT(rP) / EXPT(rH, 1.25);       // ns=n·√P/H^1.25
    bOk := TRUE;                                 // 有效
    {F} := rNs;                                  // 返回主值
""",
    py="0.0 if (rN<=0.0 or rP<=0.0 or rH<=0.0) else rN*math.sqrt(rP)/(rH**1.25)",
    ret="REAL",
)

# ---- c18903 生物质气化当量比 ER = 实际空气 / 化学计量空气
FM.FAMS["m03"] = dict(
    ins=[('rMair', 'REAL', '实际供空气量 kg/h'), ('rMbio', 'REAL', '生物质喂料量 kg/h'),
         ('rAfr', 'REAL', '化学计量空气燃料比 kg/kg')],
    outs=[('rEr', 'REAL', '当量比'), ('bOk', 'BOOL', '数据有效')],
    locs=[('rStoich', 'REAL', '化学计量空气量 kg/h')],
    body="""
    rEr := 0.0;                                  // 当量比清零
    bOk := FALSE;                                // 默认无效
    IF (rMair <= 0.0) OR (rMbio <= 0.0) OR (rAfr <= 0.0) THEN   // 任一非正
        RETURN;                                  // 参数非法
    END_IF;
    rStoich := rMbio * rAfr;                     // 化学计量空气量
    rEr := rMair / rStoich;                      // ER=实际/理论
    bOk := TRUE;                                 // 有效
    {F} := rEr;                                  // 返回主值
""",
    py="0.0 if (rMair<=0.0 or rMbio<=0.0 or rAfr<=0.0) else rMair/(rMbio*rAfr)",
    ret="REAL",
)

# ---- c18904 填埋气甲烷产率（LandGEM 一阶衰减单期式 V = L0·M·(1-e^{-kt})）
FM.FAMS["m04"] = dict(
    ins=[('rL0', 'REAL', '甲烷产生潜力 m3/t'), ('rM', 'REAL', '废物填埋量 t'),
         ('rK', 'REAL', '衰减系数 1/a'), ('rT', 'REAL', '已填埋年数 a')],
    outs=[('rV', 'REAL', '累计甲烷产量 m3'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rV := 0.0;                                   // 产量清零
    bOk := FALSE;                                // 默认无效
    IF (rL0 <= 0.0) OR (rM <= 0.0) THEN          // 潜力/存量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rK <= 0.0) OR (rT <= 0.0) THEN           // 衰减/时间非正
        RETURN;                                  // 参数非法
    END_IF;
    rV := rL0 * rM * (1.0 - EXP(-rK * rT));      // V=L0·M·(1-e^{-kt})
    bOk := TRUE;                                 // 有效
    {F} := rV;                                   // 返回主值
""",
    py="0.0 if (rL0<=0.0 or rM<=0.0 or rK<=0.0 or rT<=0.0) else rL0*rM*(1.0-math.exp(-rK*rT))",
    ret="REAL",
)

# ---- c18905 孤网储能容量配置 E = P·t/(DOD·η)
FM.FAMS["m05"] = dict(
    ins=[('rPload', 'REAL', '夜间平均负荷 kW'), ('rTnight', 'REAL', '无光照时长 h'),
         ('rDod', 'REAL', '允许放电深度 0~1'), ('rEta', 'REAL', '变流器往返效率 0~1')],
    outs=[('rEcap', 'REAL', '所需额定容量 kWh'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rEcap := 0.0;                                // 容量清零
    bOk := FALSE;                                // 默认无效
    IF (rPload <= 0.0) OR (rTnight <= 0.0) THEN  // 负荷/时长非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rDod <= 0.0) OR (rDod > 1.0) THEN        // 放电深度越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN        // 效率越界
        RETURN;                                  // 参数非法
    END_IF;
    rEcap := rPload * rTnight / (rDod * rEta);   // E=P·t/(DOD·η)
    bOk := TRUE;                                 // 有效
    {F} := rEcap;                                // 返回主值
""",
    py="0.0 if (rPload<=0.0 or rTnight<=0.0 or rDod<=0.0 or rDod>1.0 or rEta<=0.0 or rEta>1.0) else rPload*rTnight/(rDod*rEta)",
    ret="REAL",
)

# ---- c18906 PCB 蚀刻因子 EF = 2t/(Wtop-Wbottom)
FM.FAMS["m06"] = dict(
    ins=[('rT', 'REAL', '铜箔厚度 um'), ('rWtop', 'REAL', '线顶宽 um'), ('rWbot', 'REAL', '线底宽 um')],
    outs=[('rEf', 'REAL', '蚀刻因子'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rEf := 0.0;                                  // 蚀刻因子清零
    bOk := FALSE;                                // 默认无效
    IF rT <= 0.0 THEN                            // 铜厚非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rWbot <= 0.0 THEN                         // 底宽非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rWtop <= rWbot THEN                       // 侧蚀量非正
        RETURN;                                  // 无有效梯形
    END_IF;
    rEf := 2.0 * rT / (rWtop - rWbot);           // EF=2t/侧蚀量
    bOk := TRUE;                                 // 有效
    {F} := rEf;                                  // 返回主值
""",
    py="0.0 if (rT<=0.0 or rWbot<=0.0 or rWtop<=rWbot) else 2.0*rT/(rWtop-rWbot)",
    ret="REAL",
)

# ---- c18907 淬火实际冷速与临界冷速判定
FM.FAMS["m07"] = dict(
    ins=[('rT1', 'REAL', '起始温度 ℃'), ('rT2', 'REAL', '终了温度 ℃'),
         ('rTs', 'REAL', '经历时间 s'), ('rVcrit', 'REAL', '临界冷速 ℃/s')],
    outs=[('rV', 'REAL', '实际冷速 ℃/s'), ('bPass', 'BOOL', '冷速是否足淬透'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rV := 0.0;                                   // 冷速清零
    bPass := FALSE;                              // 默认不淬透
    bOk := FALSE;                                // 默认无效
    IF rTs <= 0.0 THEN                           // 时间非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT1 <= rT2 THEN                           // 温度未下降
        RETURN;                                  // 无冷却过程
    END_IF;
    rV := (rT1 - rT2) / rTs;                     // v=(T1-T2)/t
    bPass := rV >= rVcrit;                       // 足冷速则淬透
    bOk := TRUE;                                 // 有效
    {F} := rV;                                   // 返回主值
""",
    py="0.0 if (rTs<=0.0 or rT1<=rT2) else (rT1-rT2)/rTs",
    ret="REAL",
)

# ---- c18908 层合板轴向等效模量（等应变混合律 Ex=ΣEi·ti/Σti）
FM.FAMS["m08"] = dict(
    ins=[('rE1', 'REAL', '第1层模量 GPa'), ('rT1', 'REAL', '第1层厚度 mm'),
         ('rE2', 'REAL', '第2层模量 GPa'), ('rT2', 'REAL', '第2层厚度 mm'),
         ('rE3', 'REAL', '第3层模量 GPa'), ('rT3', 'REAL', '第3层厚度 mm')],
    outs=[('rEx', 'REAL', '等效轴向模量 GPa'), ('bOk', 'BOOL', '数据有效')],
    locs=[('rTt', 'REAL', '总厚度 mm')],
    body="""
    rEx := 0.0;                                  // 等效模量清零
    bOk := FALSE;                                // 默认无效
    IF (rT1 < 0.0) OR (rT2 < 0.0) OR (rT3 < 0.0) THEN   // 厚度负值
        RETURN;                                  // 参数非法
    END_IF;
    rTt := rT1 + rT2 + rT3;                      // 总厚度
    IF rTt <= 0.0 THEN                           // 总厚非正
        RETURN;                                  // 无法计算
    END_IF;
    rEx := (rE1 * rT1 + rE2 * rT2 + rE3 * rT3) / rTt;   // 混合律
    bOk := TRUE;                                 // 有效
    {F} := rEx;                                  // 返回主值
""",
    py="0.0 if (rT1<0.0 or rT2<0.0 or rT3<0.0 or (rT1+rT2+rT3)<=0.0) else (rE1*rT1+rE2*rT2+rE3*rT3)/(rT1+rT2+rT3)",
    ret="REAL",
)

# ---- c18909 二元精馏最小回流比（Underwood 饱和液体进料简化式）
FM.FAMS["m09"] = dict(
    ins=[('rXd', 'REAL', '塔顶轻组分摩尔分数'), ('rXf', 'REAL', '进料轻组分摩尔分数'),
         ('rAlpha', 'REAL', '相对挥发度')],
    outs=[('rRmin', 'REAL', '最小回流比'), ('bOk', 'BOOL', '数据有效')],
    locs=[('rDen', 'REAL', 'alpha-1'), ('rNum', 'REAL', '分子项')],
    body="""
    rRmin := 0.0;                                // 最小回流比清零
    bOk := FALSE;                                // 默认无效
    IF (rXf <= 0.0) OR (rXf >= 1.0) THEN         // 进料组成越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rXd <= rXf) OR (rXd >= 1.0) THEN         // 顶组成不高于进料
        RETURN;                                  // 无法分离
    END_IF;
    IF rAlpha <= 1.0 THEN                        // 相对挥发度须大于 1
        RETURN;                                  // 参数非法
    END_IF;
    rDen := rAlpha - 1.0;                        // 分母 alpha-1
    rNum := rXd / rXf - rAlpha * (1.0 - rXd) / (1.0 - rXf);   // 分子项
    rRmin := rNum / rDen;                        // Rmin=分子/(alpha-1)
    bOk := TRUE;                                 // 有效
    {F} := rRmin;                                // 返回主值
""",
    py="0.0 if (rXf<=0.0 or rXf>=1.0 or rXd<=rXf or rXd>=1.0 or rAlpha<=1.0) else (rXd/rXf - rAlpha*(1.0-rXd)/(1.0-rXf))/(rAlpha-1.0)",
    ret="REAL",
)

# ---- c18910 分拣线理论产能 3600/T·N·A
FM.FAMS["m10"] = dict(
    ins=[('rCycleS', 'REAL', '单工位节拍 s/件'), ('rStations', 'REAL', '并行工位数'), ('rAvail', 'REAL', '时间开动率 0~1')],
    outs=[('rTph', 'REAL', '理论产能 件/h'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rTph := 0.0;                                 // 产能清零
    bOk := FALSE;                                // 默认无效
    IF rCycleS <= 0.0 THEN                       // 节拍非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rStations <= 0.0) OR (rAvail <= 0.0) THEN   // 工位/开动率非正
        RETURN;                                  // 参数非法
    END_IF;
    rTph := 3600.0 / rCycleS * rStations * rAvail;   // 换算到小时
    bOk := TRUE;                                 // 有效
    {F} := rTph;                                 // 返回主值
""",
    py="0.0 if (rCycleS<=0.0 or rStations<=0.0 or rAvail<=0.0) else 3600.0/rCycleS*rStations*rAvail",
    ret="REAL",
)

# ---- c18911 一回路热功率 P = m·cp·ΔT
FM.FAMS["m11"] = dict(
    ins=[('rMdot', 'REAL', '冷却剂质量流量 kg/s'), ('rCp', 'REAL', '定压比热 kJ/(kg·K)'),
         ('rTin', 'REAL', '入口温度 ℃'), ('rTout', 'REAL', '出口温度 ℃')],
    outs=[('rP', 'REAL', '一回路热功率 MW'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rP := 0.0;                                   // 热功率清零
    bOk := FALSE;                                // 默认无效
    IF (rMdot <= 0.0) OR (rCp <= 0.0) THEN       // 流量/比热非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTout <= rTin THEN                        // 温升不成立
        RETURN;                                  // 无净功率
    END_IF;
    rP := rMdot * rCp * (rTout - rTin) / 1000.0; // kJ/s→MW
    bOk := TRUE;                                 // 有效
    {F} := rP;                                   // 返回主值
""",
    py="0.0 if (rMdot<=0.0 or rCp<=0.0 or rTout<=rTin) else rMdot*rCp*(rTout-rTin)/1000.0",
    ret="REAL",
)

# ---- c18912 焦炉煤气低热值（组分加权，LHV 单位 MJ/Nm3）
FM.FAMS["m12"] = dict(
    ins=[('rXh2', 'REAL', '氢气体积分数 %'), ('rXco', 'REAL', '一氧化碳体积分数 %'),
         ('rXch4', 'REAL', '甲烷体积分数 %')],
    outs=[('rLhv', 'REAL', '低热值 MJ/Nm3'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rLhv := 0.0;                                 // 热值清零
    bOk := FALSE;                                // 默认无效
    IF (rXh2 < 0.0) OR (rXco < 0.0) OR (rXch4 < 0.0) THEN   // 组分负值
        RETURN;                                  // 参数非法
    END_IF;
    IF (rXh2 + rXco + rXch4) <= 0.0 THEN         // 可燃组分全零
        RETURN;                                  // 无法计算
    END_IF;
    rLhv := (rXh2 * 10.8 + rXco * 12.6 + rXch4 * 35.8) / 100.0;   // 加权求和
    bOk := TRUE;                                 // 有效
    {F} := rLhv;                                 // 返回主值
""",
    py="0.0 if (rXh2<0.0 or rXco<0.0 or rXch4<0.0 or (rXh2+rXco+rXch4)<=0.0) else (rXh2*10.8+rXco*12.6+rXch4*35.8)/100.0",
    ret="REAL",
)

# ---- c18913 球团焙烧配碳比（固定碳质量分数口径 %）
FM.FAMS["m13"] = dict(
    ins=[('rHeat', 'REAL', '焙烧单位热耗 MJ/t'), ('rCfix', 'REAL', '燃料固定碳质量分数 0~1'),
         ('rYield', 'REAL', '燃烧效率 0~1')],
    outs=[('rC', 'REAL', '配碳比 %（占球团质量）'), ('bOk', 'BOOL', '数据有效')],
    locs=[('rKg', 'REAL', '单位需碳 kg/t')],
    body="""
    rC := 0.0;                                   // 配碳比清零
    bOk := FALSE;                                // 默认无效
    IF rHeat <= 0.0 THEN                         // 热耗非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rCfix <= 0.0) OR (rCfix > 1.0) THEN      // 碳含量越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rYield <= 0.0) OR (rYield > 1.0) THEN    // 效率越界
        RETURN;                                  // 参数非法
    END_IF;
    rKg := rHeat / (30.0 * rCfix * rYield);      // 碳热值 30 MJ/kg
    rC := rKg / 10.0;                            // kg/t → 质量百分比
    bOk := TRUE;                                 // 有效
    {F} := rC;                                   // 返回主值
""",
    py="0.0 if (rHeat<=0.0 or rCfix<=0.0 or rCfix>1.0 or rYield<=0.0 or rYield>1.0) else (rHeat/(30.0*rCfix*rYield))/10.0",
    ret="REAL",
)

# ---- c18914 轧制力 Bland-Ford 简化 F = w·√(R·Δh)·1.15σ / 1000 (kN)
FM.FAMS["m14"] = dict(
    ins=[('rW', 'REAL', '板宽 mm'), ('rR', 'REAL', '工作辊半径 mm'),
         ('rDh', 'REAL', '压下量 mm'), ('rSigma', 'REAL', '变形抗力 MPa')],
    outs=[('rF', 'REAL', '轧制力 kN'), ('bOk', 'BOOL', '数据有效')],
    locs=[('rLd', 'REAL', '接触弧长 mm'), ('rK', 'REAL', '平面变形抗力 MPa')],
    body="""
    rF := 0.0;                                   // 轧制力清零
    bOk := FALSE;                                // 默认无效
    IF (rW <= 0.0) OR (rR <= 0.0) OR (rDh <= 0.0) THEN   // 几何非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSigma <= 0.0 THEN                        // 变形抗力非正
        RETURN;                                  // 参数非法
    END_IF;
    rLd := SQRT(rR * rDh);                       // 接触弧长 Ld=√(R·Δh)
    rK := 1.15 * rSigma;                         // K=1.15σ（平面变形）
    rF := rW * rLd * rK / 1000.0;                // mm·mm·MPa→N→kN
    bOk := TRUE;                                 // 有效
    {F} := rF;                                   // 返回主值
""",
    py="0.0 if (rW<=0.0 or rR<=0.0 or rDh<=0.0 or rSigma<=0.0) else rW*math.sqrt(rR*rDh)*1.15*rSigma/1000.0",
    ret="REAL",
)

ITEMS = [
    ('m01', 'FC_DL_MethanolLoopInertPurgeCalc', 'DL_Process', 'FC',
     '甲醇合成回路惰性气控制：新鲜气含惰性气（Ar+N2+CH4）2.5 %，回路允许上限 15 %，新鲜气量 12000 Nm3/h，'
     '按稳态惰性气平衡求需弛放量与排放率（Fp=Ff·x_f/x_lim）。',
     ['甲醇', '合成回路', '惰性气', '化工'], {'rXfeed': 2.5, 'rXlimit': 15.0, 'rFfeed': 12000.0}),

    ('m02', 'FC_DL_HydroTurbineSpecificSpeedCalc', 'DL_Process', 'FC',
     '混流式水轮机选型：额定转速 150 r/min，单机出力 50000 kW，有效水头 80 m，按公制比转速式求 ns（m·kW）。',
     ['比转速', '转速系数', '水头', '混流式'], {'rN': 150.0, 'rP': 50000.0, 'rH': 80.0}),

    ('m03', 'FC_DL_BiomassGasifierErCalc', 'DL_Process', 'FC',
     '生物质气化炉当量比核算：空气 600 kg/h，木屑喂料 200 kg/h，化学计量空气燃料比 6.0 kg/kg，'
     '求实际当量比（典型空气气化窗口 0.25~0.35，本例 0.50 属富氧倾向需下调）。',
     ['生物质', '气化', '当量比', '能源'], {'rMair': 600.0, 'rMbio': 200.0, 'rAfr': 6.0}),

    ('m04', 'FC_DL_LandfillGasCh4YieldCalc', 'DL_Process', 'FC',
     '填埋场甲烷资源量评估：产甲烷潜力 100 m3/t，已填埋 50000 t，一阶衰减系数 0.05 /a，'
     '已封闭 10 a，按 LandGEM 单期式求累计甲烷产量。',
     ['产甲烷潜力', '一阶衰减', 'landgem', '固废'], {'rL0': 100.0, 'rM': 50000.0, 'rK': 0.05, 'rT': 10.0}),

    ('m05', 'FC_DL_MicrogridStorageCapacityCalc', 'DL_Process', 'FC',
     '孤网光储容量配置：夜间平均负荷 500 kW，无光照 12 h，允许放电深度 0.8，变流器往返效率 0.95，'
     '求所需电池额定容量（E=P·t/(DOD·η)）。',
     ['微网', '储能', '容量配置', '电力'], {'rPload': 500.0, 'rTnight': 12.0, 'rDod': 0.8, 'rEta': 0.95}),

    ('m06', 'FC_DL_PcbEtchFactorCalc', 'DL_Process', 'FC',
     'PCB 蚀刻品质评价：铜箔厚 35 um，线顶宽 120 um，线底宽 80 um，求蚀刻因子 EF=2t/侧蚀量'
     '（EF<2 判侧蚀过度，本例 1.75 偏低）。',
     ['PCB', '蚀刻', '线路板', '电子'], {'rT': 35.0, 'rWtop': 120.0, 'rWbot': 80.0}),

    ('m07', 'FC_DL_QuenchCoolingRateChk', 'DL_Process', 'FC',
     '淬火冷速淬透性判定：工件 800 ℃ 降至 500 ℃ 历时 12 s，材料临界冷速 20 ℃/s，'
     '求实际冷速并判是否足淬透（25 ℃/s ≥ 20 判通过）。',
     ['冷却速率', '淬透性', '临界冷速', '金相'], {'rT1': 800.0, 'rT2': 500.0, 'rTs': 12.0, 'rVcrit': 20.0}),

    ('m08', 'FC_DL_LaminateAxialModulusCalc', 'DL_Process', 'FC',
     '复合材料层合板轴向刚度估算：三层铺层 130 GPa/0.5 mm、30 GPa/1.2 mm、10 GPa/0.3 mm，'
     '按等应变混合律求等效轴向模量。',
     ['复合材料', '层合板', '模量', '铺层'], {'rE1': 130.0, 'rT1': 0.5, 'rE2': 30.0, 'rT2': 1.2, 'rE3': 10.0, 'rT3': 0.3}),

    ('m09', 'FC_DL_DistillationMinRefluxCalc', 'DL_Process', 'FC',
     '二元精馏塔回流比下限（Underwood 饱和液体进料）：塔顶轻组分 0.98，进料 0.40，相对挥发度 2.5，'
     '求最小回流比（操作回流比取 1.3~2.0 倍）。',
     ['精馏', '最小回流比', '相对挥发度', '分离'], {'rXd': 0.98, 'rXf': 0.40, 'rAlpha': 2.5}),

    ('m10', 'FC_DL_SorterThroughputCapacityCalc', 'DL_Process', 'FC',
     '交叉带分拣机产能核算：单工位节拍 2.0 s/件，并行工位 4 个，时间开动率 0.92，'
     '求理论分拣能力（3600/T·N·A）。',
     ['分拣', '物流', '产能', '输送'], {'rCycleS': 2.0, 'rStations': 4.0, 'rAvail': 0.92}),

    ('m11', 'FC_DL_PwrPrimaryLoopThermalPower', 'DL_Process', 'FC',
     '压水堆一回路热功率：冷却剂流量 4700 kg/s，定压比热 5.6 kJ/(kg·K)，进出口 292→327 ℃，'
     '按 P=m·cp·ΔT 求一回路热功率（MW）。',
     ['热功率', '冷却剂', '定压比热', '压水堆'], {'rMdot': 4700.0, 'rCp': 5.6, 'rTin': 292.0, 'rTout': 327.0}),

    ('m12', 'FC_DL_CokeOvenGasLhvCalc', 'DL_Process', 'FC',
     '焦炉煤气低热值核算：H2 58 %、CO 8 %、CH4 26 %（体积），按组分加权求低热值'
     '（LHV：H2 10.8、CO 12.6、CH4 35.8 MJ/Nm3）。',
     ['焦化', '焦炉煤气', '热值', '化工'], {'rXh2': 58.0, 'rXco': 8.0, 'rXch4': 26.0}),

    ('m13', 'FC_DL_PelletIndurationCarbonRatio', 'DL_Process', 'FC',
     '球团焙烧配碳核算：焙烧单位热耗 500 MJ/t，燃料固定碳含量 0.85，燃烧效率 0.95，'
     '按碳热值 30 MJ/kg 求配碳比（占球团质量 %）。',
     ['配碳比', '固定碳', '单位热耗', '碳热值'], {'rHeat': 500.0, 'rCfix': 0.85, 'rYield': 0.95}),

    ('m14', 'FC_DL_RollingForceBlandFordCalc', 'DL_Process', 'FC',
     '热连轧粗轧道次轧制力（Bland-Ford 简化）：板宽 1500 mm，工作辊半径 350 mm，压下量 6 mm，'
     '变形抗力 250 MPa，求轧制力 F=w·√(R·Δh)·1.15σ。',
     ['轧制', '轧机', '轧制力', '钢铁'], {'rW': 1500.0, 'rR': 350.0, 'rDh': 6.0, 'rSigma': 250.0}),
]
