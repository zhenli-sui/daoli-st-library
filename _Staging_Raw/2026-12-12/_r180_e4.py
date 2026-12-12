# -*- coding: utf-8 -*-
"""R180 班3 · E4 包：控制算法/诊断指标/工程数学 28 件（original-author）"""
from _r180_lib import Q

SPECS = [
    Q("FC_DL_PidSetpointWeightingCalc", "DL_Algo", "PID 设定值加权比例项",
      ["比例作用只对加权设定值：P = Kp·(b·SP − PV)，b 为设定值权重 0~1。",
       "b<1 可抑制设定值阶跃冲击，是串级副回路防过冲的标准手法。"],
      [("rKp", "REAL", "比例增益"), ("rB", "REAL", "设定值权重 0~1"),
       ("rSp", "REAL", "设定值"), ("rPv", "REAL", "测量值")],
      [("rP_term", "REAL", "比例项输出"), ("bOk", "BOOL", "数据有效")],
      """    rP_term := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rB < 0.0) OR (rB > 1.0) THEN
        RETURN;                            // 权重越界：整定参数错
    END_IF;
    IF rKp < 0.0 THEN
        RETURN;                            // 负增益：反作用应改用反号而非负 Kp
    END_IF;
    rP_term := rKp * (rB * rSp - rPv);     // 加权比例项
    bOk := TRUE;""",
      py="rKp*(rB*rSp-rPv)",
      vec=dict(rKp=1.5, rB=0.4, rSp=100.0, rPv=96.0),
      tags=["pid", "设定值加权", "微分"], sid="AU-PID-B-01", origin="original-author",
      boundary=["权重越 [0,1]、增益为负返回 0 且 ok=FALSE",
                "b=1 退化为标准 PID；积分与微分作用仍对全偏差 e=SP−PV 运算，不随 b 改变"],
      example="rP := FC_DL_PidSetpointWeightingCalc(1.5, 0.4, 100.0, 96.0, rOut, bOk);"),

    Q("FC_DL_VelocityFormPidIncCalc", "DL_Algo", "速度型 PID 增量",
      ["Δu = Kp·(e−e1) + Ki·e·Δt + Kd·(e−2e1+e2)/Δt；无积分饱和，适合阀位保持型执行器。",
       "速度型在手动/自动切换时天然无扰，是工程上更稳的实现形式。"],
      [("rKp", "REAL", "比例增益"), ("rKi", "REAL", "积分增益 1/s"),
       ("rKd", "REAL", "微分增益 s"), ("rE", "REAL", "本次偏差"),
       ("rE1", "REAL", "上次偏差"), ("rE2", "REAL", "上上次偏差"), ("rDt_s", "REAL", "采样周期 s")],
      [("rDu", "REAL", "输出增量"), ("bOk", "BOOL", "数据有效")],
      """    rDu := 0.0;                            // 默认出口
    bOk := FALSE;
    IF (rDt_s <= 0.0) OR (rDt_s > 60.0) THEN
        RETURN;                            // 采样周期越界：任务配置错
    END_IF;
    IF (rKp < 0.0) OR (rKi < 0.0) OR (rKd < 0.0) THEN
        RETURN;                            // 增益为负：应通过作用方向取反实现
    END_IF;
    rDu := rKp * (rE - rE1) + rKi * rE * rDt_s + rKd * (rE - 2.0 * rE1 + rE2) / rDt_s;   // 增量
    bOk := TRUE;""",
      py="rKp*(rE-rE1)+rKi*rE*rDt_s+rKd*(rE-2.0*rE1+rE2)/rDt_s",
      vec=dict(rKp=2.0, rKi=0.5, rKd=0.1, rE=1.2, rE1=0.8, rE2=0.5, rDt_s=1.0),
      tags=["pid", "速度型", "增量"], sid="AU-PID-V-01", origin="original-author",
      boundary=["采样周期越 (0,60] s、任一增益为负返回 0 且 ok=FALSE",
                "微分局促放大测量噪声：rKd 大于 0.2 s 时须串一阶滤波，否则阀位抖动"],
      example="rDu := FC_DL_VelocityFormPidIncCalc(2.0, 0.5, 0.1, 1.2, 0.8, 0.5, 1.0, rOut, bOk);"),

    Q("FC_DL_ProcessDeadTimeEstCalc", "DL_Algo", "阶跃响应两点法估纯滞后",
      ["两点法：θ = 1.3·t28 − 0.29·t63，τ = 0.67·(t63 − t28)；t28/t63 为达 28.3%/63.2% 的时间。",
       "纯滞后估不准，PID 整定必振荡；这是现场飞升曲线试验的标准折算。"],
      [("rT28_s", "REAL", "达 28.3% 响应时间 s"), ("rT63_s", "REAL", "达 63.2% 响应时间 s")],
      [("rTheta_s", "REAL", "纯滞后 s"), ("rTau_s", "REAL", "时间常数 s"), ("bOk", "BOOL", "数据有效")],
      """    rTheta_s := 0.0;                       // 默认出口
    rTau_s := 0.0;
    bOk := FALSE;
    IF (rT28_s <= 0.0) OR (rT63_s <= 0.0) THEN
        RETURN;                            // 时间点非正：飞升曲线未取到
    END_IF;
    IF rT63_s <= rT28_s THEN
        RETURN;                            // 63.2% 早于 28.3%：曲线记录反序
    END_IF;
    rTheta_s := 1.3 * rT28_s - 0.29 * rT63_s;   // 纯滞后
    rTau_s := 0.67 * (rT63_s - rT28_s);         // 时间常数
    IF rTheta_s < 0.0 THEN
        rTheta_s := 0.0;                   // 负滞后按 0 处理（自平衡快过程）
    END_IF;
    bOk := TRUE;""",
      py="1.3*rT28_s-0.29*rT63_s",
      vec=dict(rT28_s=20.0, rT63_s=65.0),
      tags=["死时间", "估计", "阶跃"], sid="AU-DEADTIME-01", origin="original-author",
      boundary=["时间点非正或 63.2% 时间不晚于 28.3% 返回 0 且 ok=FALSE",
                "阶跃幅度须 ≥5% 量程且持续到稳态；未到稳态就取点会把 τ 估小 30% 以上"],
      example="rTheta := FC_DL_ProcessDeadTimeEstCalc(20.0, 65.0, rOut, rTau, bOk);"),

    Q("FC_DL_DeadBandCompensateCalc", "DL_Algo", "执行器死区补偿",
      ["补偿输出 = u + (db/2)·sgn(e)，即在死区两侧各加半个死区的推量。",
       "不补死区会在稳态附近产生极限环，补过量又会引入过冲。"],
      [("rU", "REAL", "控制器输出 %"), ("rErr", "REAL", "偏差（带符号）"),
       ("rDb_pct", "REAL", "执行器死区 %")],
      [("rOut_pct", "REAL", "补偿后输出 %"), ("bOk", "BOOL", "数据有效")],
      """    rOut_pct := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rDb_pct < 0.0) OR (rDb_pct > 5.0) THEN
        RETURN;                            // 死区越界：超 5% 应检修执行器
    END_IF;
    rOut_pct := rU;                        // 基础输出
    IF rErr > 0.0 THEN
        rOut_pct := rU + rDb_pct / 2.0;    // 正向推半个死区
    ELSIF rErr < 0.0 THEN
        rOut_pct := rU - rDb_pct / 2.0;    // 负向推半个死区
    END_IF;
    rOut_pct := LIMIT(0.0, rOut_pct, 100.0);   // 输出限幅
    bOk := TRUE;""",
      py="max(0.0,min(100.0,rU+(rDb_pct/2.0 if rErr>0.0 else (-rDb_pct/2.0 if rErr<0.0 else 0.0))))",
      vec=dict(rU=45.0, rErr=-0.8, rDb_pct=2.0),
      tags=["死区", "补偿", "非线性"], sid="AU-DEADBAND-01", origin="original-author",
      boundary=["死区越 [0,5]% 返回 0 且 ok=FALSE；补偿后一律限幅在 [0,100]%",
                "补偿只在偏差非零时生效；偏差为 0 时不得推，否则稳态会偏移半个死区"],
      example="rO := FC_DL_DeadBandCompensateCalc(45.0, -0.8, 2.0, rOut, bOk);"),

    Q("FC_DL_RateLimitSlewCalc", "DL_Algo", "输出速率限幅",
      ["本周期输出 = 上周输出 + LIMIT(−R·Δt, R·Δt, 目标 − 上周输出)，R 为最大变化率/s。",
       "速率限幅是防止阀门被指令阶跃打坏的最经济手段，优于改 PID 参数。"],
      [("rTarget", "REAL", "目标输出 %"), ("rPrev", "REAL", "上周期输出 %"),
       ("rRate_pct_s", "REAL", "最大变化率 %/s"), ("rDt_s", "REAL", "采样周期 s")],
      [("rOut_pct", "REAL", "本周输出 %"), ("bLimited", "BOOL", "是否被限幅"),
       ("bOk", "BOOL", "数据有效")],
      """    rOut_pct := 0.0;                       // 默认出口
    bLimited := FALSE;
    bOk := FALSE;
    IF (rRate_pct_s <= 0.0) OR (rRate_pct_s > 200.0) THEN
        RETURN;                            // 变化率越界：参数未设或过大
    END_IF;
    IF (rDt_s <= 0.0) OR (rDt_s > 60.0) THEN
        RETURN;                            // 采样周期越界
    END_IF;
    rOut_pct := rPrev + LIMIT(-rRate_pct_s * rDt_s, rTarget - rPrev, rRate_pct_s * rDt_s);   // 限幅
    IF ABS(rTarget - rPrev) > rRate_pct_s * rDt_s THEN
        bLimited := TRUE;                  // 触发限幅
    END_IF;
    bOk := TRUE;""",
      py="rPrev+max(-rRate_pct_s*rDt_s,min(rRate_pct_s*rDt_s,rTarget-rPrev))",
      vec=dict(rTarget=80.0, rPrev=40.0, rRate_pct_s=10.0, rDt_s=1.0),
      tags=["速率限幅", "slew", "斜率"], sid="AU-SLEW-01", origin="original-author",
      boundary=["变化率越 (0,200] %/s、采样周期越 (0,60] s 返回 0 且 ok=FALSE",
                "限幅后必须回写 PID 积分项（抗饱和），否则积分继续累积造成反向迟滞"],
      example="rO := FC_DL_RateLimitSlewCalc(80.0, 40.0, 10.0, 1.0, rOut, bLim, bOk);"),

    Q("FC_DL_HandAutoTrackBiasCalc", "DL_Algo", "手自动无扰切换偏置",
      ["偏置 bias = 手操输出 − PID 当前输出；切回自动时把 bias 加进积分项即可无扰。",
       "无扰切换是 DCS 组态必做项，漏做会在切换瞬间打出 5~15% 的阀位跳变。"],
      [("rManOut", "REAL", "手操输出 %"), ("rPidOut", "REAL", "PID 当前输出 %")],
      [("rBias", "REAL", "跟踪偏置 %"), ("bOk", "BOOL", "数据有效")],
      """    rBias := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rManOut < 0.0) OR (rManOut > 100.0) THEN
        RETURN;                            // 手操输出越界：HMI 输入错
    END_IF;
    IF (rPidOut < -100.0) OR (rPidOut > 200.0) THEN
        RETURN;                            // PID 输出越界：限幅环节缺失
    END_IF;
    rBias := rManOut - rPidOut;            // 偏置
    bOk := TRUE;""",
      py="rManOut-rPidOut",
      vec=dict(rManOut=62.0, rPidOut=48.5),
      tags=["手自动", "跟踪", "偏置"], sid="AU-BIAS-01", origin="original-author",
      boundary=["手操输出越 [0,100]%、PID 输出越 [−100,200]% 返回 0 且 ok=FALSE",
                "偏置每周期刷新；若只在切换瞬间算一次，长时间手动后偏置会过期"],
      example="rB := FC_DL_HandAutoTrackBiasCalc(62.0, 48.5, rOut, bOk);"),

    Q("FC_DL_MpcHorizonWeightCalc", "DL_Algo", "预测控制权重衰减和",
      ["指数权重归一化因子 = (1 − ρ^N)/(1 − ρ)；用于把多步代价归一化到可比量级。",
       "ρ 取 0.95 以上等于只看近几步，长时域约束形同虚设。"],
      [("rRho", "REAL", "权重衰减因子 0~1"), ("rN", "REAL", "预测步数")],
      [("rSumW", "REAL", "权重和"), ("bOk", "BOOL", "数据有效")],
      """    rSumW := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rRho <= 0.0) OR (rRho >= 1.0) THEN
        RETURN;                            // 衰减因子越界：权重无意义
    END_IF;
    IF (rN < 1.0) OR (rN > 200.0) THEN
        RETURN;                            // 步数越界
    END_IF;
    rSumW := (1.0 - EXPT(rRho, rN)) / (1.0 - rRho);   // 几何级数和
    bOk := TRUE;""",
      py="(1.0-rRho**rN)/(1.0-rRho)",
      vec=dict(rRho=0.9, rN=10.0),
      tags=["mpc", "预测控制", "权重"], sid="AU-MPC-W-01", origin="original-author",
      boundary=["衰减因子越 (0,1)、步数越 [1,200] 返回 0 且 ok=FALSE",
                "ρ=1 时级数发散，本件按越界拒算；等权重情形应直接返回 N 而非走此式"],
      example="rS := FC_DL_MpcHorizonWeightCalc(0.9, 10.0, rOut, bOk);"),

    Q("FC_DL_FuzzySetOverlapCalc", "DL_Algo", "模糊集重叠度",
      ["两个三角隶属函数的重叠度 = 1 − |c1 − c2|/(w1 + w2)，重叠 1 为完全重合。",
       "重叠度大于 0.5 时规则库冗余，模糊推理会出现双峰输出。"],
      [("rC1", "REAL", "集合 1 中心"), ("rW1", "REAL", "集合 1 半宽"),
       ("rC2", "REAL", "集合 2 中心"), ("rW2", "REAL", "集合 2 半宽")],
      [("rOverlap", "REAL", "重叠度 0~1"), ("bOk", "BOOL", "数据有效")],
      """    rOverlap := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rW1 <= 0.0) OR (rW2 <= 0.0) THEN
        RETURN;                            // 半宽非正：隶属函数退化
    END_IF;
    rOverlap := 1.0 - ABS(rC1 - rC2) / (rW1 + rW2);   // 重叠度
    IF rOverlap < 0.0 THEN
        rOverlap := 0.0;                   // 无重叠
    END_IF;
    bOk := TRUE;""",
      py="1.0-abs(rC1-rC2)/(rW1+rW2)",
      vec=dict(rC1=0.4, rW1=0.2, rC2=0.6, rW2=0.2),
      tags=["模糊", "交集", "重叠度"], sid="AU-FUZZY-OVL-01", origin="original-author",
      boundary=["任一半宽非正返回 0 且 ok=FALSE；负重叠按 0 处理",
                "按三角形底边计重叠；高斯隶属函数须按 2σ 折算等效半宽再用本式"],
      example="rO := FC_DL_FuzzySetOverlapCalc(0.4, 0.2, 0.6, 0.2, rOut, bOk);"),

    Q("FC_DL_SequentialInterlockMaskCalc", "DL_Algo", "顺控联锁位掩码",
      ["前 n 位全 1 的掩码 = 2^n − 1；用于按步序批量使能/屏蔽联锁位。",
       "掩码算错会屏蔽掉不该屏蔽的联锁，属功能安全问题，必须逐位核对。"],
      [("rBits", "REAL", "有效联锁位数 n")],
      [("rMask", "REAL", "掩码值（十进制）"), ("bOk", "BOOL", "数据有效")],
      """    rMask := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rBits < 1.0) OR (rBits > 31.0) THEN
        RETURN;                            // 位数越界：超出单字长范围
    END_IF;
    rMask := EXPT(2.0, rBits) - 1.0;       // 低位全 1 掩码
    bOk := TRUE;""",
      py="2.0**rBits-1.0",
      vec=dict(rBits=12.0),
      tags=["顺控", "联锁", "掩码"], sid="AU-MASK-01", origin="original-author",
      boundary=["位数越 [1,31] 返回 0 且 ok=FALSE",
                "掩码按低位对齐；若联锁位在 DWORD 高位需再左移，移位前必须校验不溢出"],
      example="rM := FC_DL_SequentialInterlockMaskCalc(12.0, rOut, bOk);"),

    Q("FC_DL_StepSequenceDwellCalc", "DL_Algo", "顺控总驻留时间",
      ["总时间 = 步数 × 单步驻留 + 转换条件附加延时；用于节拍核算。",
       "顺控节拍超设计值时，先查驻留时间而非执行机构速度。"],
      [("rSteps", "REAL", "步数"), ("rDwell_s", "REAL", "单步驻留 s"),
       ("rTrans_s", "REAL", "单次转换延时 s")],
      [("rTotal_s", "REAL", "总驻留时间 s"), ("bOk", "BOOL", "数据有效")],
      """    rTotal_s := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rSteps < 1.0) OR (rSteps > 500.0) THEN
        RETURN;                            // 步数越界：顺控表未导入
    END_IF;
    IF (rDwell_s < 0.0) OR (rDwell_s > 3600.0) THEN
        RETURN;                            // 驻留时间越界
    END_IF;
    IF (rTrans_s < 0.0) OR (rTrans_s > 60.0) THEN
        RETURN;                            // 转换延时越界
    END_IF;
    rTotal_s := rSteps * rDwell_s + rSteps * rTrans_s;   // 总时间
    bOk := TRUE;""",
      py="rSteps*rDwell_s+rSteps*rTrans_s",
      vec=dict(rSteps=12.0, rDwell_s=3.5, rTrans_s=0.4),
      tags=["步序", "驻留", "顺控"], sid="AU-STEP-01", origin="original-author",
      boundary=["步数越 [1,500]、驻留时间越 [0,3600] s、转换延时越 [0,60] s 返回 0 且 ok=FALSE",
                "按串行步序计；并行分支应取最长分支而非全部相加，否则节拍虚高"],
      example="rT := FC_DL_StepSequenceDwellCalc(12.0, 3.5, 0.4, rOut, bOk);"),

    Q("FC_DL_ServoFollowingErrLimitCalc", "DL_Motion", "伺服跟随误差限值",
      ["限值 = Kv·v/60 + 静态容差，mm；Kv 为位置环增益 1/s，v 为进给速度 mm/min。",
       "限值取小会误报超差停机，取大则真超差时不报警，须按实际动态误差 2 倍设定。"],
      [("rKv", "REAL", "位置环增益 1/s"), ("rV_mmpm", "REAL", "进给速度 mm/min"),
       ("rStatic_mm", "REAL", "静态容差 mm")],
      [("rLimit_mm", "REAL", "跟随误差限值 mm"), ("bOk", "BOOL", "数据有效")],
      """    rLimit_mm := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rKv <= 0.0) OR (rKv > 200.0) THEN
        RETURN;                            // 增益越界：伺服参数未调
    END_IF;
    IF (rV_mmpm < 0.0) OR (rV_mmpm > 120000.0) THEN
        RETURN;                            // 速度越界：进给倍率错
    END_IF;
    rLimit_mm := rKv * rV_mmpm / 60.0 + rStatic_mm;   // 限值
    bOk := TRUE;""",
      py="rKv*rV_mmpm/60.0+rStatic_mm",
      vec=dict(rKv=25.0, rV_mmpm=6000.0, rStatic_mm=0.05),
      tags=["伺服", "跟随误差", "限值"], sid="AU-SERVO-01", origin="original-author",
      boundary=["增益越 (0,200] 1/s、速度越 [0,120000] mm/min 返回 0 且 ok=FALSE",
                "限值应取稳态跟随误差的 1.5~2 倍；按 1 倍设定会在加减速段频繁误报"],
      example="rL := FC_DL_ServoFollowingErrLimitCalc(25.0, 6000.0, 0.05, rOut, bOk);"),

    Q("FC_DL_CamProfileAccelCalc", "DL_Motion", "凸轮简谐加速度峰值",
      ["简谐运动峰值加速度 a = 4π²·f²·S，S 为行程；用于校核电机转矩余量。",
       "加速度峰值决定惯量转矩，算错会选小一号电机而在高速段失步。"],
      [("rF_hz", "REAL", "循环频率 Hz"), ("rS_mm", "REAL", "行程 mm")],
      [("rAcc_mm_s2", "REAL", "峰值加速度 mm/s²"), ("bOk", "BOOL", "数据有效")],
      """    rAcc_mm_s2 := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rF_hz <= 0.0) OR (rF_hz > 50.0) THEN
        RETURN;                            // 频率越界：凸轮曲线表错
    END_IF;
    IF (rS_mm < 0.0) OR (rS_mm > 2000.0) THEN
        RETURN;                            // 行程越界
    END_IF;
    rAcc_mm_s2 := 4.0 * 9.8696 * rF_hz * rF_hz * rS_mm;   // 峰值加速度
    bOk := TRUE;""",
      py="4.0*math.pi**2*rF_hz**2*rS_mm",
      vec=dict(rF_hz=2.0, rS_mm=150.0),
      tags=["凸轮", "加速度", "曲线"], sid="AU-CAM-01", origin="original-author",
      boundary=["频率越 (0,50] Hz、行程越 [0,2000] mm 返回 0 且 ok=FALSE",
                "为简谐（摆线）曲线峰值；用修正正弦或 5 次多项式时峰值系数不同，不可通用"],
      example="rA := FC_DL_CamProfileAccelCalc(2.0, 150.0, rOut, bOk);"),

    Q("FC_DL_MasterSlavePhaseOffsetCalc", "DL_Motion", "主从轴相位偏置",
      ["相位偏置 = (从轴角 − 主轴角·传动比) 归一化到 (−180, 180]，度。",
       "电子齿轮/凸轮咬合时靠它校相位，偏置超限即为丢步或编码器零位漂移。"],
      [("rMaster_deg", "REAL", "主轴角度 °"), ("rSlave_deg", "REAL", "从轴角度 °"),
       ("rRatio", "REAL", "传动比（从/主）")],
      [("rOffset_deg", "REAL", "相位偏置 °"), ("bOk", "BOOL", "数据有效")],
      """    rOffset_deg := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rRatio <= 0.0) OR (rRatio > 100.0) THEN
        RETURN;                            // 传动比越界：齿轮比配置错
    END_IF;
    rOffset_deg := rSlave_deg - rMaster_deg * rRatio;   // 原始偏置
    rOffset_deg := ((rOffset_deg + 180.0) - 360.0 * TRUNC((rOffset_deg + 180.0) / 360.0)) - 180.0;   // 归一化到 (−180,180]
    bOk := TRUE;""",
      py="((rSlave_deg-rMaster_deg*rRatio+180.0)%360.0)-180.0",
      vec=dict(rMaster_deg=370.0, rSlave_deg=15.0, rRatio=1.0),
      tags=["主轴", "从轴", "相位偏置"], sid="AU-PHASE-01", origin="original-author",
      boundary=["传动比越 (0,100] 返回 0 且 ok=FALSE",
                "归一化后 ±180° 处不连续；做趋势统计时须先解缠绕，否则均值无意义"],
      example="rO := FC_DL_MasterSlavePhaseOffsetCalc(370.0, 15.0, 1.0, rOut, bOk);"),

    Q("FC_DL_DiagDamperBacklashCalc", "DL_Device", "风门执行器空行程",
      ["空行程 = 指令反向变化量 − 阀位实际响应量，%；反映连杆与轴承间隙。",
       "空行程超 3% 时风量控制精度已不可保，须紧定连杆或换轴承。"],
      [("rCmdDelta_pct", "REAL", "指令反向变化量 %"), ("rPosDelta_pct", "REAL", "阀位实际响应量 %")],
      [("rBacklash_pct", "REAL", "空行程 %"), ("bOk", "BOOL", "数据有效")],
      """    rBacklash_pct := 0.0;                  // 默认出口
    bOk := FALSE;
    IF rCmdDelta_pct <= 0.0 THEN
        RETURN;                            // 未做反向测试：无指令变化
    END_IF;
    IF (rPosDelta_pct < 0.0) OR (rPosDelta_pct > rCmdDelta_pct) THEN
        RETURN;                            // 响应量越界：反馈信号错
    END_IF;
    rBacklash_pct := rCmdDelta_pct - rPosDelta_pct;   // 空行程
    bOk := TRUE;""",
      py="rCmdDelta_pct-rPosDelta_pct",
      vec=dict(rCmdDelta_pct=5.0, rPosDelta_pct=1.2),
      tags=["诊断", "风门", "空行程"], sid="DG-DAMPER-01", origin="original-author",
      boundary=["指令变化量非正、响应量越 [0,指令量] 返回 0 且 ok=FALSE",
                "必须在同一方向稳态后做反向阶跃；连续往复测量会把动态滞后混入空行程"],
      example="rB := FC_DL_DiagDamperBacklashCalc(5.0, 1.2, rOut, bOk);"),

    Q("FC_DL_DiagControlNoiseBandCalc", "DL_Algo", "控制信号噪声带估计",
      ["σ 估计 = 1.4826·MAD；噪声带取 3σ = 4.4478·MAD，用于滤波与报警死区设定。",
       "用标准差会被野值污染，MAD 是抗差的首选估计量。"],
      [("rMadAbs", "REAL", "一阶差分绝对中位数")],
      [("rBand", "REAL", "3σ 噪声带"), ("bOk", "BOOL", "数据有效")],
      """    rBand := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rMadAbs <= 0.0 THEN
        RETURN;                            // MAD 非正：信号恒定或样本不足
    END_IF;
    IF rMadAbs > 1000.0 THEN
        RETURN;                            // MAD 过大：野值未剔除或量纲错
    END_IF;
    rBand := 4.4478 * rMadAbs;             // 3σ 噪声带
    bOk := TRUE;""",
      py="3.0*1.4826*rMadAbs",
      vec=dict(rMadAbs=0.42),
      tags=["诊断", "控制", "噪声带"], sid="DG-NOISE-01", origin="original-author",
      boundary=["MAD 非正或超 1000 返回 0 且 ok=FALSE",
                "MAD 须由一阶差分序列取中位数后再算，直接对原信号取 MAD 会低估噪声 40%"],
      example="rB := FC_DL_DiagControlNoiseBandCalc(0.42, rOut, bOk);"),

    Q("FC_DL_DiagValveSeatLeakCalc", "DL_Device", "调节阀内漏率",
      ["内漏率 = 全关状态实测流量 / 额定流量 × 100，%；反映阀座密封失效程度。",
       "内漏 3% 以上即影响切断类回路，工艺上常被误判为前工段波动。"],
      [("rQleak_m3h", "REAL", "全关时实测流量 m³/h"), ("rQrated_m3h", "REAL", "额定流量 m³/h")],
      [("rLeak_pct", "REAL", "内漏率 %"), ("bOk", "BOOL", "数据有效")],
      """    rLeak_pct := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rQrated_m3h <= 0.0 THEN
        RETURN;                            // 额定流量非正：铭牌数据缺失
    END_IF;
    IF rQleak_m3h < 0.0 THEN
        RETURN;                            // 负流量：流量计反号
    END_IF;
    rLeak_pct := 100.0 * rQleak_m3h / rQrated_m3h;   // 内漏率
    IF rLeak_pct > 50.0 THEN
        rLeak_pct := 0.0;                  // 超 50%：阀未真正关闭或信号错
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="100.0*rQleak_m3h/rQrated_m3h",
      vec=dict(rQleak_m3h=2.4, rQrated_m3h=120.0),
      tags=["诊断", "阀门", "内漏"], sid="DG-SEAT-01", origin="original-author",
      boundary=["额定流量非正、泄漏流量为负返回 0 且 ok=FALSE；内漏率超 50% 判阀未关或信号错",
                "额定流量须为阀全开设计流量；用泵铭牌流量分母会使内漏率偏小"],
      example="rL := FC_DL_DiagValveSeatLeakCalc(2.4, 120.0, rOut, bOk);"),

    Q("FC_DL_DiagSensorFlatlineCalc", "DL_Device", "传感器死值判定阈值",
      ["死值判据：窗口内极差 < 量程×0.1%/h 视为冻结；阈值随量程线性缩放。",
       "死值是最隐蔽的故障：数值好看但不随工况变化，靠人工抄表几乎发现不了。"],
      [("rSpan", "REAL", "量程"), ("rHours", "REAL", "统计窗口 h")],
      [("rThr", "REAL", "死值判定阈值（工程量）"), ("bOk", "BOOL", "数据有效")],
      """    rThr := 0.0;                           // 默认出口
    bOk := FALSE;
    IF rSpan <= 0.0 THEN
        RETURN;                            // 量程非正：点表缺失
    END_IF;
    IF (rHours < 0.1) OR (rHours > 24.0) THEN
        RETURN;                            // 窗口越界：统计样本不足或过长
    END_IF;
    rThr := rSpan * 0.001 * rHours;        // 阈值随窗口缩放
    bOk := TRUE;""",
      py="rSpan*0.001*rHours",
      vec=dict(rSpan=100.0, rHours=2.0),
      tags=["诊断", "传感器", "死值"], sid="DG-FLAT-01", origin="original-author",
      boundary=["量程非正、窗口越 [0.1,24] h 返回 0 且 ok=FALSE",
                "窗口过短会误报（工况本就稳定）；温度类建议 ≥2 h，压力流量类 0.5 h 足够"],
      example="rT := FC_DL_DiagSensorFlatlineCalc(100.0, 2.0, rOut, bOk);"),

    Q("FC_DL_DiagRollingSpallFreqCalc", "DL_Device", "滚动体剥落特征频率",
      ["BSF = f_r·D/(2d)·[1 − (d/D)²]，f_r 为轴频、D 节圆直径、d 滚动体直径。",
       "BSF 及其实频调制是剥落的唯一可靠指标，包络谱必须按它定带宽。"],
      [("rFr_hz", "REAL", "轴旋转频率 Hz"), ("rDp_mm", "REAL", "节圆直径 mm"),
       ("rDb_mm", "REAL", "滚动体直径 mm")],
      [("rBsf_hz", "REAL", "滚动体故障频率 Hz"), ("bOk", "BOOL", "数据有效")],
      """    rBsf_hz := 0.0;                        // 默认出口
    bOk := FALSE;
    IF rFr_hz <= 0.0 THEN
        RETURN;                            // 轴频非正：转速信号缺失
    END_IF;
    IF (rDb_mm <= 0.0) OR (rDp_mm <= rDb_mm) THEN
        RETURN;                            // 直径关系错：须 d < D
    END_IF;
    rBsf_hz := rFr_hz * rDp_mm / (2.0 * rDb_mm) * (1.0 - EXPT(rDb_mm / rDp_mm, 2.0));   // BSF
    bOk := TRUE;""",
      py="rFr_hz*rDp_mm/(2.0*rDb_mm)*(1.0-(rDb_mm/rDp_mm)**2)",
      vec=dict(rFr_hz=25.0, rDp_mm=80.0, rDb_mm=12.0),
      tags=["诊断", "滚动体", "故障频率"], sid="DG-BSF-01", origin="original-author",
      boundary=["轴频非正、直径关系非 0<d<D 返回 0 且 ok=FALSE",
                "未含接触角项 cosα；角接触轴承 α=15~25°，不修正会使 BSF 偏 3~8%"],
      example="rF := FC_DL_DiagRollingSpallFreqCalc(25.0, 80.0, 12.0, rOut, bOk);"),

    Q("FC_DL_DiagRotorBarBrokenCalc", "DL_Device", "转子断条边频幅值比",
      ["边频比 = 20·log10(A_side/A_fund)，dB；边频出现在 (1±2s)f1 处。",
       "−35 dB 以下尚属正常，−25 dB 以上断条已可确认，中间区段须跟踪趋势。"],
      [("rSide", "REAL", "边频幅值"), ("rFund", "REAL", "基波幅值")],
      [("rRatio_dB", "REAL", "边频幅值比 dB"), ("bOk", "BOOL", "数据有效")],
      """    rRatio_dB := 0.0;                      // 默认出口
    bOk := FALSE;
    IF rFund <= 0.0 THEN
        RETURN;                            // 基波为零：频谱未取到
    END_IF;
    IF rSide <= 0.0 THEN
        RETURN;                            // 边频为零：无法取对数
    END_IF;
    rRatio_dB := 20.0 * LOG(rSide / rFund);   // 分贝比
    bOk := TRUE;""",
      py="20.0*math.log10(rSide/rFund)",
      vec=dict(rSide=0.18, rFund=1.0),
      tags=["诊断", "断条", "电流谱"], sid="DG-ROTBAR-01", origin="original-author",
      boundary=["基波或边频为非正返回 0 且 ok=FALSE",
                "须在满载稳态下测；轻载时边频本就低，用轻载数据判断条会造成大量误报"],
      example="rD := FC_DL_DiagRotorBarBrokenCalc(0.18, 1.0, rOut, bOk);"),

    Q("FC_DL_DiagInsulationPolarizationIndexCalc", "DL_Device", "绝缘极化指数",
      ["PI = R10min / R1min；PI ≥ 2.0 良好，< 1.5 表明受潮或老化。",
       "PI 比单次绝缘电阻更能排除温度与体积影响，是电机交接试验必测项。"],
      [("rR1min_MOhm", "REAL", "1 min 绝缘电阻 MΩ"), ("rR10min_MOhm", "REAL", "10 min 绝缘电阻 MΩ")],
      [("rPI", "REAL", "极化指数"), ("bOk", "BOOL", "数据有效")],
      """    rPI := 0.0;                            // 默认出口
    bOk := FALSE;
    IF rR1min_MOhm <= 0.0 THEN
        RETURN;                            // 1 min 值非正：未加压或表计故障
    END_IF;
    rPI := rR10min_MOhm / rR1min_MOhm;     // 极化指数
    IF rPI > 10.0 THEN
        rPI := 0.0;                        // 超 10：表计读数异常
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="rR10min_MOhm/rR1min_MOhm",
      vec=dict(rR1min_MOhm=500.0, rR10min_MOhm=1250.0),
      tags=["诊断", "绝缘", "极化指数"], sid="DG-PI-01", origin="original-author",
      boundary=["1 min 值为非正返回 0 且 ok=FALSE；PI 超 10 判读表异常",
                "绕组温度每升 10 K，绝缘电阻约降一半；比较 PI 时两端温度须同区间"],
      example="rPI := FC_DL_DiagInsulationPolarizationIndexCalc(500.0, 1250.0, rOut, bOk);"),

    Q("FC_DL_DiagTransformerWindingTempCalc", "DL_Device", "变压器绕组温度推算",
      ["绕组热点 = 顶层油温 + Δθ_cu·K²，K 为负载率；Δθ_cu 为额定铜油温差。",
       "绕组温度是绝缘寿命的唯一直接量，油温单独看会低估热点 15~25 K。"],
      [("rOilTop_C", "REAL", "顶层油温 °C"), ("rDcu_K", "REAL", "额定铜油温差 K"),
       ("rK", "REAL", "负载率 0~2")],
      [("rWinding_C", "REAL", "绕组热点温度 °C"), ("bOk", "BOOL", "数据有效")],
      """    rWinding_C := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rOilTop_C < -40.0) OR (rOilTop_C > 120.0) THEN
        RETURN;                            // 油温越界：温度计故障
    END_IF;
    IF (rDcu_K <= 0.0) OR (rDcu_K > 40.0) THEN
        RETURN;                            // 铜油温差越界：铭牌温升数据缺失
    END_IF;
    IF (rK < 0.0) OR (rK > 2.0) THEN
        RETURN;                            // 负载率越界
    END_IF;
    rWinding_C := rOilTop_C + rDcu_K * rK * rK;   // 热点温度
    bOk := TRUE;""",
      py="rOilTop_C+rDcu_K*rK*rK",
      vec=dict(rOilTop_C=68.0, rDcu_K=20.0, rK=1.1),
      tags=["诊断", "变压器", "绕组温度"], sid="DG-WTEMP-01", origin="original-author",
      boundary=["油温越 [−40,120] °C、铜油温差越 (0,40] K、负载率越 [0,2] 返回 0 且 ok=FALSE",
                "为稳态热点；短时过载的暂态热点还须叠加热点时间常数（油浸式 5~15 min）"],
      example="rT := FC_DL_DiagTransformerWindingTempCalc(68.0, 20.0, 1.1, rOut, bOk);"),

    Q("FC_DL_DiagOilParticleIndexCalc", "DL_Device", "油液清洁度等级",
      ["ISO 4406 等级码 = log2(N/0.1)，N 为每 mL 大于 4 μm 的颗粒数。",
       "清洁度每降一级，轴承寿命约减半，是液压系统最经济的维护指标。"],
      [("rCount_mL", "REAL", "每 mL 颗粒数（>4 μm）")],
      [("rCode", "REAL", "ISO 清洁度等级码"), ("bOk", "BOOL", "数据有效")],
      """    rCode := 0.0;                          // 默认出口
    bOk := FALSE;
    IF rCount_mL <= 0.0 THEN
        RETURN;                            // 无颗粒：计数无效或未取样
    END_IF;
    IF rCount_mL > 2500000.0 THEN
        RETURN;                            // 超 25 级上限：超出 ISO 编码范围
    END_IF;
    rCode := LOG(rCount_mL / 0.1) / 0.6931;   // 以 2 为底取对数
    rCode := ROUND(rCode);                 // 等级码取整
    bOk := TRUE;""",
      py="round(math.log(rCount_mL/0.1)/math.log(2.0))",
      vec=dict(rCount_mL=2500.0),
      tags=["诊断", "油液", "颗粒度"], sid="DG-OIL-01", origin="original-author",
      boundary=["颗粒数非正或超 2.5e6 返回 0 且 ok=FALSE",
                "ISO 4406 用 >4/>6/>14 μm 三档三个码；本件只算 >4 μm 首码，报告须标明"],
      example="rC := FC_DL_DiagOilParticleIndexCalc(2500.0, rOut, bOk);"),

    Q("FC_DL_DiagFlowDeviationCalc", "DL_Device", "流量偏差率",
      ["偏差 = (实测 − 基准)/基准 × 100，%；基准取同工况历史中位或设计值。",
       "偏差 ±5% 内属正常波动，±10% 持续 30 min 应触发过滤器/泵检查。"],
      [("rMeas", "REAL", "实测流量 m³/h"), ("rRef", "REAL", "基准流量 m³/h")],
      [("rDev_pct", "REAL", "偏差率 %"), ("bOk", "BOOL", "数据有效")],
      """    rDev_pct := 0.0;                       // 默认出口
    bOk := FALSE;
    IF rRef <= 0.0 THEN
        RETURN;                            // 基准非正：无参考工况
    END_IF;
    IF rMeas < 0.0 THEN
        RETURN;                            // 负流量：流量计反号
    END_IF;
    rDev_pct := 100.0 * (rMeas - rRef) / rRef;   // 偏差率
    bOk := TRUE;""",
      py="100.0*(rMeas-rRef)/rRef",
      vec=dict(rMeas=118.5, rRef=120.0),
      tags=["诊断", "流量", "偏差"], sid="DG-FLOW-01", origin="original-author",
      boundary=["基准非正、实测为负返回 0 且 ok=FALSE",
                "基准必须同工况（同阀位、同转速）；跨工况比较的偏差毫无诊断价值"],
      example="rD := FC_DL_DiagFlowDeviationCalc(118.5, 120.0, rOut, bOk);"),

    Q("FC_DL_DiagCompressorDischTempCalc", "DL_Device", "压缩机排气温度预测",
      ["T2 = T1·(p2/p1)^((k−1)/k)/η_poly，绝对温标；偏离预测值 8 K 以上说明气阀或冷却异常。",
       "排气温度是往复机最灵敏的健康指标，比振动早数周报警。"],
      [("rT1_C", "REAL", "吸气温度 °C"), ("rP1_bar", "REAL", "吸气压力 bar"),
       ("rP2_bar", "REAL", "排气压力 bar"), ("rK", "REAL", "绝热指数（空气 1.4）"),
       ("rEff", "REAL", "多变效率 0~1")],
      [("rT2_C", "REAL", "预测排气温度 °C"), ("bOk", "BOOL", "数据有效")],
      """    rT2_C := 0.0;                          // 默认出口
    bOk := FALSE;
    IF (rP1_bar <= 0.0) OR (rP2_bar <= rP1_bar) THEN
        RETURN;                            // 压力关系错：须 p2 > p1 > 0
    END_IF;
    IF (rK < 1.2) OR (rK > 1.5) THEN
        RETURN;                            // 绝热指数越界：气体种类错
    END_IF;
    IF (rEff <= 0.4) OR (rEff > 1.0) THEN
        RETURN;                            // 效率越界
    END_IF;
    rT2_C := (rT1_C + 273.15) * EXPT(rP2_bar / rP1_bar, (rK - 1.0) / rK) / rEff - 273.15;   // 排气温度
    IF rT2_C > 250.0 THEN
        rT2_C := 0.0;                      // 超 250 °C：须立即停机检查
        RETURN;
    END_IF;
    bOk := TRUE;""",
      py="(rT1_C+273.15)*(rP2_bar/rP1_bar)**((rK-1.0)/rK)/rEff-273.15",
      vec=dict(rT1_C=35.0, rP1_bar=1.0, rP2_bar=8.0, rK=1.4, rEff=0.85),
      tags=["诊断", "压缩机", "排气温度"], sid="DG-CMP-T-01", origin="original-author",
      boundary=["压力关系非 p2>p1>0、绝热指数越 [1.2,1.5]、效率越 (0.4,1] 返回 0 且 ok=FALSE",
                "按多变过程算；喷油螺杆的油冷效应会使实测低于预测 15~30 K，须按机型修正"],
      example="rT := FC_DL_DiagCompressorDischTempCalc(35.0, 1.0, 8.0, 1.4, 0.85, rOut, bOk);"),

    Q("FC_DL_DiagHxrFoulingFactorCalc", "DL_Device", "换热器污垢热阻反算",
      ["R_f = 1/K_实测 − 1/K_洁净，(m²·K)/W；由运行数据反推结垢程度。",
       "R_f 达设计值 1.5 倍即应清洗，靠进出口温差人工判断通常已晚两个月。"],
      [("rKmeas_Wm2K", "REAL", "实测总传热系数 W/(m²·K)"), ("rKclean_Wm2K", "REAL", "洁净总传热系数 W/(m²·K)")],
      [("rRf_m2KW", "REAL", "污垢热阻 (m²·K)/W"), ("bOk", "BOOL", "数据有效")],
      """    rRf_m2KW := 0.0;                       // 默认出口
    bOk := FALSE;
    IF (rKmeas_Wm2K <= 0.0) OR (rKclean_Wm2K <= 0.0) THEN
        RETURN;                            // K 非正：热平衡数据不足
    END_IF;
    IF rKmeas_Wm2K > rKclean_Wm2K * 1.1 THEN
        RETURN;                            // 实测高于洁净 10%：K_clean 取值失效
    END_IF;
    rRf_m2KW := 1.0 / rKmeas_Wm2K - 1.0 / rKclean_Wm2K;   // 污垢热阻
    IF rRf_m2KW < 0.0 THEN
        rRf_m2KW := 0.0;                   // 负值归零（测量误差带内）
    END_IF;
    bOk := TRUE;""",
      py="1.0/rKmeas_Wm2K-1.0/rKclean_Wm2K",
      vec=dict(rKmeas_Wm2K=520.0, rKclean_Wm2K=800.0),
      tags=["诊断", "换热器", "污垢系数"], sid="DG-HXR-RF-01", origin="original-author",
      boundary=["K 非正、实测 K 高于洁净 K 的 1.1 倍返回 0 且 ok=FALSE；负热阻归零",
                "K_clean 须为投运初期同流量实测值；用设计值当洁净值会把污垢热阻算偏大"],
      example="rR := FC_DL_DiagHxrFoulingFactorCalc(520.0, 800.0, rOut, bOk);"),

    Q("FC_DL_Matrix3x3InverseCalc", "DL_MathData", "3×3 矩阵行列式",
      ["按萨吕斯展开：det = a11(a22a33−a23a32) − a12(a21a33−a23a31) + a13(a21a32−a22a31)。",
       "行列式是姿态解算与坐标变换可逆性的判据，接近 0 时逆变换不可用。"],
      [("rA11", "REAL", "a11"), ("rA12", "REAL", "a12"), ("rA13", "REAL", "a13"),
       ("rA21", "REAL", "a21"), ("rA22", "REAL", "a22"), ("rA23", "REAL", "a23"),
       ("rA31", "REAL", "a31"), ("rA32", "REAL", "a32"), ("rA33", "REAL", "a33")],
      [("rDet", "REAL", "行列式"), ("bSingular", "BOOL", "是否奇异（|det|<1e-9）"),
       ("bOk", "BOOL", "数据有效")],
      """    rDet := 0.0;                           // 默认出口
    bSingular := FALSE;
    bOk := FALSE;
    IF ABS(rA11) + ABS(rA22) + ABS(rA33) <= 0.0 THEN
        RETURN;                            // 对角全零：矩阵未赋值
    END_IF;
    rDet := rA11 * (rA22 * rA33 - rA23 * rA32)
            - rA12 * (rA21 * rA33 - rA23 * rA31)
            + rA13 * (rA21 * rA32 - rA22 * rA31);   // 萨吕斯展开
    IF ABS(rDet) < 1.0E-9 THEN
        bSingular := TRUE;                 // 奇异：不可求逆
    END_IF;
    bOk := TRUE;""",
      py="rA11*(rA22*rA33-rA23*rA32)-rA12*(rA21*rA33-rA23*rA31)+rA13*(rA21*rA32-rA22*rA31)",
      vec=dict(rA11=2.0, rA12=1.0, rA13=0.0, rA21=1.0, rA22=3.0, rA23=1.0,
               rA31=0.0, rA32=1.0, rA33=4.0),
      tags=["矩阵", "求逆", "3x3"], sid="MA-DET3-01", origin="original-author",
      boundary=["对角元全零返回 0 且 ok=FALSE；|det|<1e-9 置 bSingular 但 ok 仍为 TRUE",
                "只判可逆性，不输出逆矩阵；求逆时须按 det 归一化并校验条件数"],
      example="rD := FC_DL_Matrix3x3InverseCalc(2.0, 1.0, 0.0, 1.0, 3.0, 1.0, 0.0, 1.0, 4.0, rOut, bSing, bOk);"),

    Q("FC_DL_MovingRegressionSlopeCalc", "DL_MathData", "滑动窗线性回归斜率",
      ["斜率 = Σ(x−x̄)(y−ȳ)/Σ(x−x̄)²，等间隔采样时 x 取索引即可。",
       "斜率用于趋势报警，比差分更抗噪声，是缓慢漂移的唯一可靠判据。"],
      [("rSxy", "REAL", "Σ(x−x̄)(y−ȳ)"), ("rSxx", "REAL", "Σ(x−x̄)²")],
      [("rSlope", "REAL", "回归斜率"), ("bOk", "BOOL", "数据有效")],
      """    rSlope := 0.0;                         // 默认出口
    bOk := FALSE;
    IF rSxx <= 0.0 THEN
        RETURN;                            // 自变量方差为零：样本无变化
    END_IF;
    rSlope := rSxy / rSxx;                 // 最小二乘斜率
    bOk := TRUE;""",
      py="rSxy/rSxx",
      vec=dict(rSxy=12.6, rSxx=28.0),
      tags=["回归", "斜率", "滑动窗"], sid="MA-SLOPE-01", origin="original-author",
      boundary=["Sxx 非正返回 0 且 ok=FALSE",
                "Sxy/Sxx 须先中心化再累加；直接用 Σxy/Σx² 会带进截距误差，斜率偏高"],
      example="rS := FC_DL_MovingRegressionSlopeCalc(12.6, 28.0, rOut, bOk);"),

    Q("FC_DL_HarmonicOrderMagCalc", "DL_MathData", "阶次谱幅值折算",
      ["单边幅值 = 2/N·√(a²+b²)，a/b 为傅里叶系数；用于把 FFT 结果折算成物理幅值。",
       "漏掉 2/N 与单边因子是振动分析里最常见的量纲错误，幅值会差 N 倍。"],
      [("rN", "REAL", "采样点数 N"), ("rA", "REAL", "余弦系数"), ("rB", "REAL", "正弦系数")],
      [("rMag", "REAL", "单边幅值"), ("bOk", "BOOL", "数据有效")],
      """    rMag := 0.0;                           // 默认出口
    bOk := FALSE;
    IF (rN < 8.0) OR (rN > 65536.0) THEN
        RETURN;                            // 点数越界：样本不足或超上限
    END_IF;
    rMag := 2.0 / rN * SQRT(rA * rA + rB * rB);   // 单边幅值
    bOk := TRUE;""",
      py="2.0/rN*math.sqrt(rA*rA+rB*rB)",
      vec=dict(rN=1024.0, rA=30.0, rB=40.0),
      tags=["谐波", "阶次", "幅值"], sid="MA-HARM-01", origin="original-author",
      boundary=["点数越 [8,65536] 返回 0 且 ok=FALSE",
                "直流分量（k=0）不乘 2；对本件公式须另设分支，否则直流幅值差一倍"],
      example="rM := FC_DL_HarmonicOrderMagCalc(1024.0, 30.0, 40.0, rOut, bOk);"),
]
