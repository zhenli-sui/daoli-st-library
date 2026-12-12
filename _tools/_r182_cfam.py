# -*- coding: utf-8 -*-
"""R182 控制/诊断族（D 路径 original-author）：闭环调节、状态机、诊断判据、安全仪表统计。

与 _r182_fam 同构：{F} 代函数名，py 为闭式，验收向量由 emit 回代。
约定：所有带记忆量的件均把上周期状态作为 VAR_INPUT 显式传入，件内不藏状态。
"""


def F(ins, outs, body, py, locs=(), ret="REAL", deps=None):
    return dict(ins=ins, outs=outs, body=body, py=py, locs=list(locs), ret=ret, deps=deps)


OK = ("bOk", "BOOL", "数据有效")

# ---------------- g01 带死区的偏差 ----------------
g01 = F(
    [("rSp", "REAL", "设定值"), ("rPv", "REAL", "过程值"), ("rDb", "REAL", "死区半宽")],
    [("rErr", "REAL", "去死区后偏差"), OK],
    """    rErr := 0.0;                                  // 偏差清零
    bOk := FALSE;                                 // 默认无效
    IF rDb < 0.0 THEN                             // 死区为负
        RETURN;                                   // 参数非法
    END_IF;
    rRaw := rPv - rSp;                            // 原始偏差
    IF ABS(rRaw) <= rDb THEN                      // 落在死区内
        rErr := 0.0;                              // 死区内不动作，抑制阀颤
    ELSE
        rErr := rRaw - rDb * 1.0;                 // 只输出超出死区的部分（负侧由符号带回）
        IF rRaw < 0.0 THEN                        // 负向越死区
            rErr := rRaw + rDb;                   // 负侧补偿
        END_IF;
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rErr;                                  // 返回主值
""",
    "0.0 if rDb<0.0 else (0.0 if abs(rPv-rSp)<=rDb else ((rPv-rSp)-rDb if (rPv-rSp)>=0.0 else (rPv-rSp)+rDb))",
    locs=[("rRaw", "REAL", "原始偏差")],
)

# ---------------- g02 速率限制 ----------------
g02 = F(
    [("rTarget", "REAL", "目标值"), ("rPrev", "REAL", "上周期输出"), ("rRate", "REAL", "最大变化率 /s"),
     ("rDt", "REAL", "周期 s")],
    [("rOut", "REAL", "限速后输出"), OK],
    """    rOut := rPrev;                                // 默认保持
    bOk := FALSE;                                 // 默认无效
    IF (rRate <= 0.0) OR (rDt <= 0.0) THEN        // 速率/周期非正
        RETURN;                                   // 保持上值
    END_IF;
    rStep := rRate * rDt;                         // 本周最大步长
    rDelta := rTarget - rPrev;                    // 需要变化量
    IF rDelta > rStep THEN                        // 上升过快
        rOut := rPrev + rStep;                    // 按最大步长爬升
    ELSIF rDelta < -rStep THEN                    // 下降过快
        rOut := rPrev - rStep;                    // 按最大步长下降
    ELSE
        rOut := rTarget;                          // 未越限，直接到位
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rOut;                                  // 返回主值
""",
    "rPrev if (rRate<=0.0 or rDt<=0.0) else (rPrev+rRate*rDt if (rTarget-rPrev)>rRate*rDt else (rPrev-rRate*rDt if (rTarget-rPrev)<-rRate*rDt else rTarget))",
    locs=[("rStep", "REAL", "单周步长"), ("rDelta", "REAL", "待变化量")],
)

# ---------------- g03 升温所需时间 ----------------
g03 = F(
    [("rTnow", "REAL", "当前温度 ℃"), ("rTtarget", "REAL", "目标温度 ℃"),
     ("rRate", "REAL", "允许升温速率 ℃/min")],
    [("rMin", "REAL", "所需时间 min"), OK],
    """    rMin := 0.0;                                  // 时间清零
    bOk := FALSE;                                 // 默认无效
    IF rRate <= 0.0 THEN                          // 速率非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rTtarget < rTnow THEN                      // 目标低于当前
        RETURN;                                   // 属降温，另算
    END_IF;
    rMin := (rTtarget - rTnow) / rRate;           // t=ΔT/v
    bOk := TRUE;                                  // 有效
    {F} := rMin;                                  // 返回主值
""",
    "0.0 if (rRate<=0.0 or rTtarget<rTnow) else (rTtarget-rTnow)/rRate",
)

# ---------------- g04 一阶滤波 ----------------
g04 = F(
    [("rIn", "REAL", "本周期采样"), ("rPrev", "REAL", "上周期滤波值"),
     ("rTau", "REAL", "时间常数 s"), ("rDt", "REAL", "周期 s")],
    [("rOut", "REAL", "滤波输出"), OK],
    """    rOut := rPrev;                                // 默认保持
    bOk := FALSE;                                 // 默认无效
    IF (rTau < 0.0) OR (rDt <= 0.0) THEN          // 时间常数/周期非法
        RETURN;                                   // 保持上值
    END_IF;
    IF rTau <= 0.0 THEN                           // 零时间常数
        rOut := rIn;                              // 直通
        bOk := TRUE;                              // 有效
        {F} := rOut;                              // 返回
        RETURN;                                   // 提前出口
    END_IF;
    rA := rDt / (rTau + rDt);                     // 离散化系数
    rOut := rA * rIn + (1.0 - rA) * rPrev;        // y=αx+(1-α)y⁻¹
    bOk := TRUE;                                  // 有效
    {F} := rOut;                                  // 返回主值
""",
    "rPrev if (rTau<0.0 or rDt<=0.0) else (rIn if rTau<=0.0 else rDt/(rTau+rDt)*rIn+(1.0-rDt/(rTau+rDt))*rPrev)",
    locs=[("rA", "REAL", "滤波系数")],
)

# ---------------- g05 滑动平均（环缓冲） ----------------
g05 = F(
    [("rNew", "REAL", "新采样"), ("rOld", "REAL", "将被挤出队列的最老采样"),
     ("rSum", "REAL", "上一周期队列和"), ("rN", "REAL", "队列长度")],
    [("rAvg", "REAL", "滑动平均"), ("rSumNew", "REAL", "更新后队列和"), OK],
    """    rAvg := 0.0;                                  // 均值清零
    rSumNew := rSum;                              // 默认和不变
    bOk := FALSE;                                 // 默认无效
    IF rN <= 0.0 THEN                             // 队列长度非正
        RETURN;                                   // 参数非法
    END_IF;
    rSumNew := rSum - rOld + rNew;                // 出队老值、入队新值
    rAvg := rSumNew / rN;                         // 均值=Σ/N
    IF ABS(rAvg) > 1.0E9 THEN                     // 数值发散
        rAvg := 0.0;                              // 判采样异常
        rSumNew := 0.0;                           // 队列和复位
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rAvg;                                  // 返回主值
""",
    "0.0 if (rN<=0.0 or abs((rSum-rOld+rNew)/rN)>1.0e9) else (rSum-rOld+rNew)/rN",
)

# ---------------- g06 增益调度插值 ----------------
g06 = F(
    [("rPv", "REAL", "调度变量"), ("rPvLo", "REAL", "区间下限"), ("rPvHi", "REAL", "区间上限"),
     ("rKlo", "REAL", "下限增益"), ("rKhi", "REAL", "上限增益")],
    [("rKp", "REAL", "插值增益"), OK],
    """    rKp := rKlo;                                  // 默认取下限增益
    bOk := FALSE;                                 // 默认无效
    IF rPvHi <= rPvLo THEN                        // 区间非法
        RETURN;                                   // 无法插值
    END_IF;
    IF rPv <= rPvLo THEN                          // 低于下限
        rKp := rKlo;                              // 取下限值
    ELSIF rPv >= rPvHi THEN                       // 高于上限
        rKp := rKhi;                              // 取上限值
    ELSE
        rKp := rKlo + (rKhi - rKlo) * (rPv - rPvLo) / (rPvHi - rPvLo);   // 线性插值
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rKp;                                   // 返回主值
""",
    "rKlo if rPvHi<=rPvLo else (rKlo if rPv<=rPvLo else (rKhi if rPv>=rPvHi else rKlo+(rKhi-rKlo)*(rPv-rPvLo)/(rPvHi-rPvLo)))",
)

# ---------------- g07 阀门粘滞指数 ----------------
g07 = F(
    [("rBreakaway", "REAL", "启动压差 bar"), ("rRunning", "REAL", "滑动压差 bar"),
     ("rSpan", "REAL", "执行机构量程 bar")],
    [("rStic", "REAL", "粘滞指数 %"), OK],
    """    rStic := 0.0;                                 // 指数清零
    bOk := FALSE;                                 // 默认无效
    IF rSpan <= 0.0 THEN                          // 量程非正
        RETURN;                                   // 参数非法
    END_IF;
    IF rBreakaway < rRunning THEN                 // 启动压差小于滑动压差
        RETURN;                                   // 违反粘滞定义
    END_IF;
    rStic := (rBreakaway - rRunning) / rSpan * 100.0;   // 粘滞度=(启动-滑动)/量程
    IF rStic > 50.0 THEN                          // 超 50% 判卡涩
        bOk := FALSE;                             // 明确置无效
        {F} := rStic;                             // 但仍回真实指数供诊断
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rStic;                                 // 返回主值
""",
    "0.0 if (rSpan<=0.0 or rBreakaway<rRunning) else (rBreakaway-rRunning)/rSpan*100.0",
)

# ---------------- g08 安全仪表 PFDavg ----------------
g08 = F(
    [("rLambdaDu", "REAL", "未检出危险失效率 /h"), ("rTi", "REAL", "检验测试间隔 h"),
     ("rBeta", "REAL", "共因失效因子 0~1")],
    [("rPfd", "REAL", "平均失效概率"), OK],
    """    rPfd := 0.0;                                  // PFD 清零
    bOk := FALSE;                                 // 默认无效
    IF (rLambdaDu <= 0.0) OR (rTi <= 0.0) THEN    // 失效率/间隔非正
        RETURN;                                   // 参数非法
    END_IF;
    IF (rBeta < 0.0) OR (rBeta > 1.0) THEN        // 共因因子越界
        RETURN;                                   // 不得负值或超 1
    END_IF;
    rPfd := rLambdaDu * rTi * 0.5;                // 1oo1：PFD=λ·TI/2
    rPfd := rPfd + rBeta * rLambdaDu * rTi * 0.5; // 叠加共因贡献
    IF rPfd > 0.1 THEN                            // 超 SIL1 下限
        bOk := FALSE;                             // 不满足 SIL1
        {F} := rPfd;                              // 回真实值
        RETURN;                                   // 提前出口
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rPfd;                                  // 返回主值
""",
    "0.0 if (rLambdaDu<=0.0 or rTi<=0.0 or rBeta<0.0 or rBeta>1.0) else rLambdaDu*rTi*0.5*(1.0+rBeta)",
)

# ---------------- g09 三取二中值表决 ----------------
g09 = F(
    [("rA", "REAL", "通道 A"), ("rB", "REAL", "通道 B"), ("rC", "REAL", "通道 C"),
     ("rTol", "REAL", "通道间允许偏差")],
    [("rOut", "REAL", "表决输出"), ("bTrip", "BOOL", "是否触发"), ("bDev", "BOOL", "通道偏差超限"), OK],
    """    rOut := rA;                                   // 默认取 A
    bTrip := FALSE;                               // 默认不动作
    bDev := FALSE;                                // 默认无偏差
    bOk := FALSE;                                 // 默认无效
    rHi := rA;                                    // 三者取大
    IF rB > rHi THEN
        rHi := rB;
    END_IF;
    IF rC > rHi THEN
        rHi := rC;
    END_IF;
    rLo := rA;                                    // 三者取小
    IF rB < rLo THEN
        rLo := rB;
    END_IF;
    IF rC < rLo THEN
        rLo := rC;
    END_IF;
    rOut := rA + rB + rC - rHi - rLo;             // 中值=和-最大-最小
    IF (rHi - rLo) > rTol THEN                    // 通道离散度超限
        bDev := TRUE;                             // 标记偏差
    END_IF;
    IF rOut > 0.0 THEN                            // 判据：中值超阈值
        bTrip := TRUE;                            // 二取二成立才动作
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rOut;                                  // 返回主值
""",
    "((rA+rB+rC)-max(rA,rB,rC)-min(rA,rB,rC))",
    locs=[("rHi", "REAL", "最大通道"), ("rLo", "REAL", "最小通道")],
)

# ---------------- g10 批处理阶段剩余时间 ----------------
g10 = F(
    [("rTotal", "REAL", "阶段设定时长 s"), ("rElapsed", "REAL", "已运行时长 s"),
     ("rRampSec", "REAL", "降速段预留 s")],
    [("rRemain", "REAL", "剩余时间 s"), ("rPct", "REAL", "完成度 %"), OK],
    """    rRemain := 0.0;                               // 剩余清零
    rPct := 0.0;                                  // 完成度清零
    bOk := FALSE;                                 // 默认无效
    IF rTotal <= 0.0 THEN                         // 总时长非正
        RETURN;                                   // 参数非法
    END_IF;
    IF (rElapsed < 0.0) OR (rRampSec < 0.0) THEN  // 已运行/预留为负
        RETURN;                                   // 参数非法
    END_IF;
    rRemain := rTotal - rElapsed;                 // 剩余=总-已用
    IF rRemain < 0.0 THEN                         // 超时
        rRemain := 0.0;                           // 钳位到 0
    END_IF;
    rPct := rElapsed / rTotal * 100.0;            // 完成度
    IF rPct > 100.0 THEN
        rPct := 100.0;                            // 封顶
    END_IF;
    bOk := TRUE;                                  // 有效
    {F} := rRemain;                               // 返回主值
""",
    "0.0 if (rTotal<=0.0 or rElapsed<0.0 or rRampSec<0.0) else max(0.0,rTotal-rElapsed)",
)

FAMS = dict(g01=g01, g02=g02, g03=g03, g04=g04, g05=g05, g06=g06, g07=g07, g08=g08,
            g09=g09, g10=g10)
