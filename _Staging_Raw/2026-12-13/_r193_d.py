# -*- coding: utf-8 -*-
"""R193 D 段：AUTHOR 主创 6 件（origin=original-author）。
补位桶：B3 控制（3 件）/ B5 诊断（2 件）/ B2 数学（1 件）。
ST 体与 py 闭式同构；验收向量由 py 侧独立回代，禁手写。
"""
import sys

sys.path.insert(0, r"C:\Library\_tools")
import _r183_fam as FM

# ---- d01 继电反馈自整定：临界增益 Ku 与 ZN PID 参数
FM.FAMS["d01"] = dict(
    ins=[('rD', 'REAL', '继电输出幅值 %'), ('rA', 'REAL', '被控量振荡幅值 %'),
         ('rTu', 'REAL', '临界振荡周期 s')],
    outs=[('rKu', 'REAL', '临界增益'), ('rKp', 'REAL', 'PID 比例增益'),
          ('rTi', 'REAL', '积分时间 s'), ('rTd', 'REAL', '微分时间 s'), ('bOk', 'BOOL', '参数是否可用')],
    locs=[],
    body="""
    rKu := 0.0;                                   // 临界增益清零
    rKp := 0.0;                                   // 比例增益清零
    rTi := 0.0;                                   // 积分时间清零
    rTd := 0.0;                                   // 微分时间清零
    bOk := FALSE;                                 // 默认不可用
    IF rD <= 0.0 THEN                             // 继电幅值非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rA <= 0.0 THEN                             // 振荡幅值为零
        RETURN;                                   // 未起振，无法整定
    END_IF;
    IF rTu <= 0.0 THEN                            // 周期非正
        RETURN;                                   // 参数非法
    END_IF;
    rKu := 4.0 * rD / (3.14159265 * rA);          // 描述函数法：N(a)=4d/(πa)
    rKp := 0.6 * rKu;                             // Ziegler-Nichols PID 比例
    rTi := 0.5 * rTu;                             // 积分时间＝半个临界周期
    rTd := 0.125 * rTu;                           // 微分时间＝1/8 临界周期
    IF (rKu >= 0.1) AND (rKu <= 1000.0) THEN      // 增益在可实现带
        bOk := TRUE;                              // 参数可用
    END_IF;
    {F} := rKp;                                   // 返回比例增益
""",
    py="0.0 if (rD<=0.0 or rA<=0.0 or rTu<=0.0) else 0.6*(4.0*rD/(3.141592653589793*rA))",
    ret="REAL",
)

# ---- d02 双回路相对增益矩阵（RGA）配对校核
FM.FAMS["d02"] = dict(
    ins=[('rK11', 'REAL', '回路1 对 1 号操纵量增益'), ('rK12', 'REAL', '回路1 对 2 号操纵量增益'),
         ('rK21', 'REAL', '回路2 对 1 号操纵量增益'), ('rK22', 'REAL', '回路2 对 2 号操纵量增益')],
    outs=[('rRga11', 'REAL', '相对增益 λ11'), ('rRga12', 'REAL', '相对增益 λ12'),
          ('rCouple', 'REAL', '耦合度 %'), ('bOk', 'BOOL', '对角配对是否合理')],
    locs=[('rDen', 'REAL', '开环增益行列式')],
    body="""
    rRga11 := 0.0;                                // λ11 清零
    rRga12 := 0.0;                                // λ12 清零
    rCouple := 0.0;                               // 耦合度清零
    bOk := FALSE;                                 // 默认配对不合理
    rDen := 0.0;                                  // 行列式清零
    IF (rK11 <= 0.0) OR (rK22 <= 0.0) THEN         // 对角增益非正
        RETURN;                                   // 无法算 RGA
    END_IF;
    rDen := rK11 * rK22 - rK12 * rK21;            // 开环增益行列式
    IF rDen <= 0.0 THEN                           // 行列式非正
        RETURN;                                   // 系统病态，配对无意义
    END_IF;
    rRga11 := rK11 * rK22 / rDen;                 // Bristol 相对增益定义
    rRga12 := 1.0 - rRga11;                       // 同一行两元素之和为 1
    rCouple := ABS(rRga11 - 1.0) * 100.0;         // 相对 1 的偏离即耦合强度
    IF (rRga11 >= 0.67) AND (rRga11 <= 1.5) THEN   // 1/1.5 ~ 1/0.67 常用可接受带
        bOk := TRUE;                              // 对角配对合理
    END_IF;
    {F} := rRga11;                                // 返回 λ11
""",
    py="0.0 if (rK11<=0.0 or rK22<=0.0 or (rK11*rK22-rK12*rK21)<=0.0) else rK11*rK22/(rK11*rK22-rK12*rK21)",
    ret="REAL",
)

# ---- d03 串级控制：主副回路扫描周期比与副回路采样充分性
FM.FAMS["d03"] = dict(
    ins=[('rMasterMs', 'REAL', '主回路周期 ms'), ('rSlaveMs', 'REAL', '副回路周期 ms'),
         ('rTau', 'REAL', '副回路时间常数 s')],
    outs=[('rRatio', 'REAL', '主副周期比'), ('rNeedMs', 'REAL', '副回路周期上限 ms'),
          ('rSamples', 'REAL', '每时间常数采样数'), ('bOk', 'BOOL', '层级配置是否合理')],
    locs=[],
    body="""
    rRatio := 0.0;                                // 周期比清零
    rNeedMs := 0.0;                               // 周期上限清零
    rSamples := 0.0;                              // 采样数清零
    bOk := FALSE;                                 // 默认不合理
    IF rMasterMs <= 0.0 THEN                      // 主周期非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rSlaveMs <= 0.0 THEN                       // 副周期非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rTau <= 0.0 THEN                           // 时间常数非正
        RETURN;                                   // 无法判采样充分性
    END_IF;
    rRatio := rMasterMs / rSlaveMs;               // 主副周期比
    rNeedMs := rTau * 1000.0 / 10.0;              // 副回路周期不超 τ/10
    rSamples := rTau * 1000.0 / rSlaveMs;         // 每时间常数采样次数
    IF (rRatio >= 3.0) AND (rSlaveMs <= rNeedMs) THEN  // 分层解耦且采样充分
        bOk := TRUE;                              // 配置合理
    END_IF;
    {F} := rRatio;                                // 返回主副周期比
""",
    py="0.0 if (rMasterMs<=0.0 or rSlaveMs<=0.0 or rTau<=0.0) else rMasterMs/rSlaveMs",
    ret="REAL",
)

# ---- d04 SIS 证明测试间隔经济优化诊断
FM.FAMS["d04"] = dict(
    ins=[('rLambdaDU', 'REAL', '未检出危险失效率 1/h'), ('rTi', 'REAL', '当前测试间隔 h'),
         ('rC', 'REAL', '单次测试成本 元'), ('rCu', 'REAL', '失效代价 元/h')],
    outs=[('rPfd', 'REAL', '平均要求时失效概率'), ('rTiOpt', 'REAL', '经济最优间隔 h'),
          ('rCost', 'REAL', '当前年化成本 元/年'), ('rSave', 'REAL', '最优方案节省 %'), ('bOk', 'BOOL', 'PFD 是否满足 SIL2')],
    locs=[('rCostOpt', 'REAL', '最优年化成本 元/年')],
    body="""
    rPfd := 0.0;                                  // PFD 清零
    rTiOpt := 0.0;                                // 最优间隔清零
    rCost := 0.0;                                 // 当前成本清零
    rSave := 0.0;                                 // 节省比例清零
    bOk := FALSE;                                 // 默认不满足
    rCostOpt := 0.0;                              // 最优成本清零
    IF rLambdaDU <= 0.0 THEN                      // 失效率非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rTi <= 0.0 THEN                            // 测试间隔非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rC <= 0.0 THEN                             // 测试成本非正
        RETURN;                                   // 无优化意义
    END_IF;
    IF rCu <= 0.0 THEN                            // 失效代价非正
        RETURN;                                   // 无法建成本函数
    END_IF;
    rPfd := rLambdaDU * rTi / 2.0;                // 1oo1 简化：梯形近似
    rTiOpt := SQRT(2.0 * 8760.0 * rC / (rCu * rLambdaDU));  // 年化成本极小点
    rCost := 8760.0 * rC / rTi + rCu * rPfd;      // 测试成本 + 期望失效代价
    rCostOpt := 8760.0 * rC / rTiOpt + rCu * rLambdaDU * rTiOpt / 2.0;
    rSave := (rCost - rCostOpt) / rCost * 100.0;  // 相对当前节省
    IF rPfd <= 0.01 THEN                          // SIL2 下限 1E-2
        bOk := TRUE;                              // 满足
    END_IF;
    {F} := rTiOpt;                                // 返回经济最优间隔
""",
    py="0.0 if (rLambdaDU<=0.0 or rTi<=0.0 or rC<=0.0 or rCu<=0.0) else math.sqrt(2.0*8760.0*rC/(rCu*rLambdaDU))",
    ret="REAL",
)

# ---- d05 执行器阶跃响应诊断：增益/时间常数/平均速度/评级
FM.FAMS["d05"] = dict(
    ins=[('rCmd0', 'REAL', '阶跃前指令 %'), ('rCmd1', 'REAL', '阶跃后指令 %'),
         ('rPos0', 'REAL', '阶跃前反馈 %'), ('rPos1', 'REAL', '阶跃后反馈 %'),
         ('rT63', 'REAL', '达 63 % 行程时间 s'), ('rDead', 'REAL', '死区时间 s')],
    outs=[('rGain', 'REAL', '行程增益'), ('rTau', 'REAL', '时间常数 s'),
          ('rRate', 'REAL', '平均行程速度 %/s'), ('iGrade', 'INT', '健康评级 1 优 2 可 3 差'),
          ('bOk', 'BOOL', '增益是否在容差内')],
    locs=[],
    body="""
    rGain := 0.0;                                 // 增益清零
    rTau := 0.0;                                  // 时间常数清零
    rRate := 0.0;                                 // 速度清零
    iGrade := 3;                                  // 默认评级差
    bOk := FALSE;                                 // 默认超差
    IF rCmd1 <= rCmd0 THEN                        // 指令未上升
        RETURN;                                   // 非正向阶跃
    END_IF;
    IF rT63 <= 0.0 THEN                           // 响应时间非正
        RETURN;                                   // 参数非法
    END_IF;
    IF (rDead < 0.0) OR (rDead >= rT63) THEN       // 死区不合理
        RETURN;                                   // 参数非法
    END_IF;
    rGain := (rPos1 - rPos0) / (rCmd1 - rCmd0);   // 实际行程/指令变化
    rTau := rT63 - rDead;                         // 一阶近似时间常数
    rRate := (rPos1 - rPos0) / rT63;              // 含死区的平均速度
    IF (rGain >= 0.9) AND (rGain <= 1.1) THEN      // 增益容差 ±10 %
        bOk := TRUE;                              // 通过
    END_IF;
    IF (rGain >= 0.95) AND (rGain <= 1.05) AND (rTau <= 5.0) THEN
        iGrade := 1;                              // 优：增益准、响应快
    ELSIF (rGain >= 0.9) AND (rGain <= 1.1) AND (rTau <= 10.0) THEN
        iGrade := 2;                              // 可：容差内但响应偏慢
    END_IF;
    {F} := rGain;                                 // 返回行程增益
""",
    py="0.0 if (rCmd1<=rCmd0 or rT63<=0.0 or rDead<0.0 or rDead>=rT63) else (rPos1-rPos0)/(rCmd1-rCmd0)",
    ret="REAL",
)

# ---- d06 Holt 双指数平滑趋势外推
FM.FAMS["d06"] = dict(
    ins=[('rX', 'REAL', '本期观测'), ('rLevel', 'REAL', '上期水平'),
         ('rTrend', 'REAL', '上期趋势'), ('rAlpha', 'REAL', '水平平滑系数'),
         ('rBeta', 'REAL', '趋势平滑系数')],
    outs=[('rLevelNew', 'REAL', '本期水平'), ('rTrendNew', 'REAL', '本期趋势'),
          ('rFcst', 'REAL', '下期预测'), ('rResid', 'REAL', '本期残差'), ('bOk', 'BOOL', '系数是否合法')],
    locs=[],
    body="""
    rLevelNew := 0.0;                             // 水平清零
    rTrendNew := 0.0;                             // 趋势清零
    rFcst := 0.0;                                 // 预测清零
    rResid := 0.0;                                // 残差清零
    bOk := FALSE;                                 // 默认系数非法
    IF (rAlpha <= 0.0) OR (rAlpha >= 1.0) THEN     // 水平系数越界
        RETURN;                                   // 参数非法
    END_IF;
    IF (rBeta <= 0.0) OR (rBeta >= 1.0) THEN       // 趋势系数越界
        RETURN;                                   // 参数非法
    END_IF;
    rLevelNew := rAlpha * rX + (1.0 - rAlpha) * (rLevel + rTrend);  // 含趋势的水平更新
    rTrendNew := rBeta * (rLevelNew - rLevel) + (1.0 - rBeta) * rTrend;  // 趋势更新
    rFcst := rLevelNew + rTrendNew;               // 一步外推
    rResid := rX - rLevelNew;                     // 本期残差
    IF ABS(rResid) <= ABS(rLevelNew) + 1.0 THEN    // 残差未失控
        bOk := TRUE;                              // 系数可用
    END_IF;
    {F} := rFcst;                                 // 返回下期预测
""",
    py="0.0 if (rAlpha<=0.0 or rAlpha>=1.0 or rBeta<=0.0 or rBeta>=1.0) else (rAlpha*rX+(1.0-rAlpha)*(rLevel+rTrend)) + (rBeta*((rAlpha*rX+(1.0-rAlpha)*(rLevel+rTrend))-rLevel)+(1.0-rBeta)*rTrend)",
    ret="REAL",
)

ITEMS = [
    ("d01", "FC_DL_RelayFeedbackTuneCalc", "DL_Algo", "FUNCTION",
     "继电反馈自整定：以继电输出幅值与被控量振荡幅值按描述函数法求临界增益 Ku=4d/(πa)，"
     "再按 Ziegler-Nichols 给 PID 三参数（0.6Ku / 0.5Tu / 0.125Tu），用于投运前一键整定与整定结果复核。",
     ["自整定", "继电反馈", "临界增益", "振荡周期", "relay feedback", "autotune"],
     dict(rD=5.0, rA=2.0, rTu=40.0)),
    ("d02", "FC_DL_TwoLoopRgaPairingCalc", "DL_Algo", "FUNCTION",
     "双回路相对增益矩阵（RGA）配对校核：按 Bristol 定义由 2×2 开环增益阵求 λ11=K11K22/|K|，"
     "λ12=1-λ11，偏离 1 的幅度即耦合度，λ11 落 0.67~1.5 之外即判应交叉配对，用于多变量回路组态。",
     ["相对增益", "回路配对", "解耦", "耦合", "rga", "pairing"],
     dict(rK11=2.0, rK12=0.5, rK21=0.4, rK22=1.5)),
    ("d03", "FC_DL_CascadeScanRatioChk", "DL_Algo", "FUNCTION",
     "串级控制扫描周期配置校核：主副回路周期比不小于 3 保证分层解耦，副回路周期不超其时间常数的 1/10"
     "保证采样充分，两项同时满足才判配置合理，用于程序任务分配与周期设定的上线前检查。",
     ["串级控制", "扫描周期", "时间常数", "采样", "cascade", "scan time"],
     dict(rMasterMs=100.0, rSlaveMs=20.0, rTau=0.5)),
    ("d04", "FC_DL_SisProofTestIntervalOptCalc", "DL_Algo", "FUNCTION",
     "SIS 证明测试间隔经济优化诊断：PFDavg 按 λDU·TI/2 求，年化成本为测试成本与期望失效代价之和，"
     "对 TI 求极小得经济最优间隔并与当前间隔比较给出节省率，同时按 1E-2 判是否仍满足 SIL2。",
     ["安全仪表", "证明测试间隔", "测试成本", "经济优化", "proof test", "interval"],
     dict(rLambdaDU=0.000001, rTi=8760.0, rC=5000.0, rCu=2000000.0)),
    ("d05", "FC_DL_ActuatorStepResponseDiag", "DL_Algo", "FUNCTION",
     "执行器阶跃响应诊断：由指令阶跃与反馈行程求增益、扣除死区后的时间常数与平均行程速度，"
     "增益出 ±10 % 容差判卡涩或标定漂移，再按时常数分三档评级，用于调节阀预测性维护与定期体检。",
     ["诊断", "执行器体检", "阶跃响应", "时间常数", "step response", "travel gain"],
     dict(rCmd0=0.0, rCmd1=50.0, rPos0=0.0, rPos1=48.0, rT63=6.0, rDead=1.5)),
    ("d06", "FC_DL_HoltDoubleExpTrendCalc", "DL_MathData", "FUNCTION",
     "Holt 双指数平滑趋势外推：水平项用含趋势的一步预测做加权，趋势项用水平增量再平滑，"
     "两步合成下一期预测并给残差，用于负荷/流量短周期趋势预测与平滑系数在线评估。",
     ["双指数平滑", "趋势外推", "时间序列", "残差", "holt", "smoothing"],
     dict(rX=110.0, rLevel=100.0, rTrend=2.0, rAlpha=0.3, rBeta=0.2)),
]
