# -*- coding: utf-8 -*-
"""R190 D 段：AUTHOR 主创 6 件（origin=original-author）。
控制算法（前馈增益整定 / 相位裕度）、功能安全（SIS 响应时间预算）、
批处理（传热面积放大）、数据结构（哈希槽位探测）、诊断（阀门行程退化趋势）。
ST 体与 py 闭式同构；验收向量由 emit 的 py 侧独立回代，禁手写。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- q01 静态前馈增益整定 Kf = -Kd/Kp
FM.FAMS["q01"] = dict(
    ins=[('rKp', 'REAL', '被控通道过程增益'), ('rKd', 'REAL', '扰动通道增益')],
    outs=[('rKf', 'REAL', '前馈增益（含符号）'), ('bValid', 'BOOL', '是否在合理区间'), ('bOk', 'BOOL', '数据有效')],
    locs=[],
    body="""
    rKf := 0.0;                                  // 前馈增益清零
    bValid := FALSE;                             // 默认不可用
    bOk := FALSE;                                // 默认无效
    IF ABS(rKp) < 0.000001 THEN                  // 被控通道增益为零
        RETURN;                                  // 无法整定
    END_IF;
    rKf := -rKd / rKp;                           // 静态前馈 Kf=-Kd/Kp
    IF ABS(rKf) <= 5.0 THEN                      // 增益过大将放大扰动噪声
        bValid := TRUE;                          // 判可投用
    END_IF;
    bOk := TRUE;                                 // 有效
    {F} := rKf;                                  // 返回前馈增益
""",
    py="0.0 if abs(rKp)<0.000001 else -rKd/rKp",
    ret="REAL",
)

# ---- q02 一阶惯性加纯滞后回路的相位裕度
FM.FAMS["q02"] = dict(
    ins=[('rOmegaC', 'REAL', '开环截止频率 rad/s'), ('rTau', 'REAL', '主导时间常数 s'),
         ('rL', 'REAL', '纯滞后时间 s'), ('rPmMin', 'REAL', '相位裕度下限 °')],
    outs=[('rPm', 'REAL', '相位裕度 °'), ('rPhase', 'REAL', '截止处滞后 °'), ('bStable', 'BOOL', '是否满足裕度')],
    locs=[],
    body="""
    rPm := 0.0;                                  // 裕度清零
    rPhase := 0.0;                               // 滞后清零
    bStable := FALSE;                            // 默认不满足
    IF rOmegaC <= 0.0 THEN                       // 频率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTau < 0.0 THEN                           // 时间常数负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rL < 0.0 THEN                             // 滞后负值
        RETURN;                                  // 参数非法
    END_IF;
    rPhase := ATAN(rOmegaC * rTau) * 57.29577951 + rOmegaC * rL * 57.29577951;  // 惯性+滞后相角
    rPm := 180.0 - rPhase;                       // 相位裕度
    IF rPm >= rPmMin THEN                        // 达裕度下限
        bStable := TRUE;                         // 判稳定裕度足够
    END_IF;
    {F} := rPm;                                  // 返回相位裕度
""",
    py="0.0 if (rOmegaC<=0.0 or rTau<0.0 or rL<0.0) else 180.0-(math.atan(rOmegaC*rTau)*57.29577951+rOmegaC*rL*57.29577951)",
    ret="REAL",
)

# ---- q03 SIS 安全响应时间预算
FM.FAMS["q03"] = dict(
    ins=[('rTs', 'REAL', '传感器响应时间 ms'), ('rTl', 'REAL', '逻辑求解器响应时间 ms'),
         ('rTf', 'REAL', '最终元件响应时间 ms'), ('rPst', 'REAL', '过程安全时间 ms')],
    outs=[('rSrt', 'REAL', '回路安全响应时间 ms'), ('rRatio', 'REAL', '占过程安全时间 %'), ('bOk', 'BOOL', '是否满足')],
    locs=[],
    body="""
    rSrt := 0.0;                                 // 响应时间清零
    rRatio := 0.0;                               // 占比清零
    bOk := FALSE;                                // 默认不满足
    IF (rTs < 0.0) OR (rTl < 0.0) OR (rTf < 0.0) THEN   // 任一分项负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rPst <= 0.0 THEN                          // 过程安全时间非正
        RETURN;                                  // 无法判定
    END_IF;
    rSrt := rTs + rTl + rTf;                     // 串联响应时间累加
    rRatio := rSrt / rPst * 100.0;               // 占 PST 百分比
    IF rSrt <= 0.5 * rPst THEN                   // 取 PST 的 50 % 作为余量
        bOk := TRUE;                             // 判满足
    END_IF;
    {F} := rSrt;                                 // 返回总响应时间
""",
    py="0.0 if (rTs<0.0 or rTl<0.0 or rTf<0.0 or rPst<=0.0) else rTs+rTl+rTf",
    ret="REAL",
)

# ---- q04 批次放大：单位体积传热面积衰减
FM.FAMS["q04"] = dict(
    ins=[('rV1', 'REAL', '中试釜有效容积 m3'), ('rV2', 'REAL', '生产釜有效容积 m3'),
         ('rDefMax', 'REAL', '允许单位体积面积衰减倍数')],
    outs=[('rAreaRatio', 'REAL', '面积放大比'), ('rDeficit', 'REAL', '单位体积面积衰减倍数'),
          ('bWarn', 'BOOL', '是否需延长批时')],
    locs=[('rVr', 'REAL', '容积比')],
    body="""
    rVr := 0.0;                                  // 容积比清零
    rAreaRatio := 0.0;                           // 面积比清零
    rDeficit := 0.0;                             // 衰减倍数清零
    bWarn := FALSE;                              // 默认不告警
    IF rV1 <= 0.0 THEN                           // 中试容积非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rV2 <= 0.0 THEN                           // 生产容积非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rV2 < rV1 THEN                            // 非放大工况
        RETURN;                                  // 参数非法
    END_IF;
    rVr := rV2 / rV1;                            // 容积比
    rAreaRatio := EXPT(rVr, 0.6666667);          // 几何相似 A∝V^(2/3)
    rDeficit := EXPT(rVr, 0.3333333);            // 单位体积面积 ∝V^(-1/3)
    IF rDeficit > rDefMax THEN                   // 衰减超允许
        bWarn := TRUE;                           // 需延长批时或强化传热
    END_IF;
    {F} := rDeficit;                             // 返回衰减倍数
""",
    py="0.0 if (rV1<=0.0 or rV2<=0.0 or rV2<rV1) else (rV2/rV1)**(1.0/3.0)",
    ret="REAL",
)

# ---- q05 哈希表开放寻址槽位计算（数据结构）
FM.FAMS["q05"] = dict(
    ins=[('iKey', 'DINT', '记录键值'), ('iSize', 'DINT', '表长（建议取素数）'),
         ('iProbe', 'DINT', '线性探测步数')],
    outs=[('iSlot', 'DINT', '候选槽位下标'), ('bWrapped', 'BOOL', '是否发生回绕'), ('bOk', 'BOOL', '数据有效')],
    locs=[('iBase', 'DINT', '初始散列槽位'), ('iRaw', 'DINT', '未回绕下标')],
    body="""
    iSlot := 0;                                  // 槽位清零
    iBase := 0;                                  // 初始槽位清零
    iRaw := 0;                                   // 未回绕下标清零
    bWrapped := FALSE;                           // 默认无回绕
    bOk := FALSE;                                // 默认无效
    IF iSize < 2 THEN                            // 表长过小
        RETURN;                                  // 参数非法
    END_IF;
    IF iProbe < 0 THEN                           // 探测步数负值
        RETURN;                                  // 参数非法
    END_IF;
    iBase := iKey MOD iSize;                     // 除法散列（MOD 为二元运算符）
    IF iBase < 0 THEN                            // 负键散列为负
        iBase := iBase + iSize;                  // 归入正向区间
    END_IF;
    iRaw := iBase + iProbe;                      // 线性探测偏移
    iSlot := iRaw MOD iSize;                     // 回绕到表内
    IF iRaw >= iSize THEN                        // 越过表尾
        bWrapped := TRUE;                        // 置回绕标志
    END_IF;
    bOk := TRUE;                                 // 有效
    {F} := iSlot;                                // 返回槽位
""",
    py="0 if (iSize<2 or iProbe<0) else ((iKey%iSize)+iProbe)%iSize",
    ret="DINT",
)

# ---- q06 调节阀行程时间退化趋势外推
FM.FAMS["q06"] = dict(
    ins=[('rTbase', 'REAL', '投运基线行程时间 s'), ('rTnow', 'REAL', '当前行程时间 s'),
         ('rHours', 'REAL', '累计动作运行小时 h'), ('rTh', 'REAL', '行程时间报警阈值 +%')],
    outs=[('rDeg', 'REAL', '行程时间退化率 %'), ('rRate', 'REAL', '退化速度 %/kh'),
          ('rEtaKh', 'REAL', '距阈值剩余运行小时 kh'), ('bAlarm', 'BOOL', '是否已超阈值')],
    locs=[],
    body="""
    rDeg := 0.0;                                 // 退化率清零
    rRate := 0.0;                                // 退化速度清零
    rEtaKh := 0.0;                               // 剩余时间清零
    bAlarm := FALSE;                             // 默认不报警
    IF rTbase <= 0.0 THEN                        // 基线非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rHours <= 0.0 THEN                        // 运行小时非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTh <= 0.0 THEN                           // 阈值非正
        RETURN;                                  // 参数非法
    END_IF;
    rDeg := (rTnow - rTbase) / rTbase * 100.0;   // 相对基线退化百分比
    rRate := rDeg / (rHours / 1000.0);           // 折算 %/kh
    IF rDeg >= rTh THEN                          // 已达阈值
        bAlarm := TRUE;                          // 置报警
        rEtaKh := 0.0;                           // 剩余时间为零
    ELSE
        IF rRate > 0.0 THEN                      // 退化趋势为正
            rEtaKh := (rTh - rDeg) / rRate;      // 线性外推到阈值
        ELSE
            rEtaKh := -1.0;                      // 无退化趋势
        END_IF;
    END_IF;
    {F} := rDeg;                                 // 返回退化率
""",
    py="0.0 if (rTbase<=0.0 or rHours<=0.0 or rTh<=0.0) else (rTnow-rTbase)/rTbase*100.0",
    ret="REAL",
)

ITEMS = [
    ('q01', 'FC_DL_StaticFeedforwardGainTune', 'DL_Algo', 'FC',
     '静态前馈增益整定：被控通道增益 2.0、扰动通道增益 0.5，按 Kf=-Kd/Kp 得 -0.25，'
     '幅值小于 5 判可投用（增益过大将放大扰动噪声）。',
     ['前馈', '增益整定', '扰动', '控制'], {'rKp': 2.0, 'rKd': 0.5}),

    ('q02', 'FC_DL_LoopPhaseMarginCalc', 'DL_Algo', 'FC',
     '一阶惯性加纯滞后回路相位裕度：截止频率 1.0 rad/s、时间常数 0.5 s、滞后 0.2 s，'
     '截止处滞后 38.02°，相位裕度 141.98° 满足 30° 下限。',
     ['相位裕度', '频域', '整定', '稳定'], {'rOmegaC': 1.0, 'rTau': 0.5, 'rL': 0.2, 'rPmMin': 30.0}),

    ('q03', 'FC_DL_SisResponseTimeBudgetChk', 'DL_Algo', 'FC',
     'SIS 回路安全响应时间预算：传感器 50 ms、逻辑 20 ms、最终元件 80 ms 共 150 ms，'
     '占过程安全时间 600 ms 的 25 %，低于 50 % 上限判满足。',
     ['功能安全', '响应时间', 'SIS', '预算'], {'rTs': 50.0, 'rTl': 20.0, 'rTf': 80.0, 'rPst': 600.0}),

    ('q04', 'FC_DL_BatchHeatAreaScaleupCalc', 'DL_Algo', 'FC',
     '批次放大单位体积传热面积衰减：中试 1 m3 放大到 1000 m3，面积比 100、'
     '单位体积面积衰减 10 倍，超允许 3 倍故提示延长批时或强化传热。',
     ['放大', '传热面积', '批处理', '相似'], {'rV1': 1.0, 'rV2': 1000.0, 'rDefMax': 3.0}),

    ('q05', 'FC_DL_HashSlotProbeIndexCalc', 'DL_Algo', 'FC',
     '哈希表开放寻址槽位计算：键 1234、表长 97（素数）、探测步 0，散列得槽位 70，'
     '未回绕；负键先归入正向区间，越表尾置回绕标志。',
     ['哈希', '开放寻址', '数据结构', '槽位'], {'iKey': 1234, 'iSize': 97, 'iProbe': 0}),

    ('q06', 'FC_DL_ValveStrokeDegradeTrendCalc', 'DL_Algo', 'FC',
     '调节阀行程时间退化趋势：基线 12 s、当前 15 s、累计 2000 h，退化 25 %，'
     '退化速度 12.5 %/kh，按阈值 30 % 外推剩余 0.4 kh 将报警（当前未超）。',
     ['行程时间', '退化', '趋势外推', '执行机构'], {'rTbase': 12.0, 'rTnow': 15.0, 'rHours': 2000.0, 'rTh': 30.0}),
]
