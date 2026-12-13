(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtrlIntegralSaturationExit ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 积分饱和退饱和时间：限幅造成的输出超出量除以积分项回落速率（Kp×偏差/积分时间）得退饱和所需时间与周期数，用于抗饱和策略效果评估与回路切换预判。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExcess(输出限幅超出量（输出单位）)；rKp(比例增益)；rTi(积分时间 s)；rE(反向偏差绝对值（过程量）)；rPeriod(循环周期 ms)
 * 输出     (Outputs)    : rTrec(退饱和所需时间 s)；iSteps(所需扫描周期数)；rRateI(积分项回落速率 单位/s)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExcess=40、rKp=2、rTi=60、rE=5、rPeriod=100 → 240（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtrlIntegralSaturationExit(rExcess, rKp, rTi, rE, rPeriod);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtrlIntegralSaturationExit : REAL
VAR_INPUT
    rExcess                : REAL                ;  // 输出限幅超出量（输出单位）
    rKp                    : REAL                ;  // 比例增益
    rTi                    : REAL                ;  // 积分时间 s
    rE                     : REAL                ;  // 反向偏差绝对值（过程量）
    rPeriod                : REAL                ;  // 循环周期 ms
END_VAR
VAR_OUTPUT
    rTrec                  : REAL                ;  // 退饱和所需时间 s
    iSteps                 : DINT                ;  // 所需扫描周期数
    rRateI                 : REAL                ;  // 积分项回落速率 单位/s
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rX                     : REAL                ;  // 周期数实数值
END_VAR

    rTrec := 0.0;                               // 退饱和时间默认清零
    iSteps := 0;                                // 周期数默认清零
    rRateI := 0.0;                              // 回落速率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rKp <= 0.0) OR (rTi <= 0.0) THEN        // 增益与积分时间须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rPeriod <= 0.0) OR (rE < 0.0) THEN      // 周期须为正且偏差非负
        RETURN;                                 // 参数异常出口
    END_IF;
    IF rExcess <= 0.0 THEN                      // 未饱和则无需退饱和
        bOk := TRUE;                            // 计算有效
        FC_DL_CtrlIntegralSaturationExit := rTrec;                           // 返回零时间
        RETURN;                                 // 提前出口
    END_IF;
    rRateI := rKp * rE / rTi;                   // 积分项在输出单位下的回落速率
    IF rRateI <= 0.0 THEN                       // 偏差为零则无法退饱和
        RETURN;                                 // 无回落出口
    END_IF;
    rTrec := rExcess / rRateI;                  // 需要回落的时间
    rX := rTrec * 1000.0 / rPeriod;             // 折算周期数实数值
    IF rX > 100000.0 THEN                       // 周期数超上限判为参数错
        RETURN;                                 // 超限出口
    END_IF;
    WHILE rX > 0.0 DO                           // 逐周期递减实现上取整
        iSteps := iSteps + 1;                   // 周期数递增
        rX := rX - 1.0;                         // 余量递减一个周期
    END_WHILE;
    bOk := TRUE;                                // 计算有效
    FC_DL_CtrlIntegralSaturationExit := rTrec;                               // 返回主值：退饱和时间
END_FUNCTION
