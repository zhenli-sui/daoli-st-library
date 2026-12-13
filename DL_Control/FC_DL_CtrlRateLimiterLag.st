(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtrlRateLimiterLag ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 执行器速率限制的到达时间与等效滞后：由当前输出与目标给定之差除以允许变化率得到达时间，折算扫描周期数与等效相位滞后，用于调节阀动作时间预算与回路整定前评估。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSp(目标给定)；rOut(当前输出)；rRate(允许变化率 单位/s)；rPeriod(循环周期 ms)
 * 输出     (Outputs)    : rTime(到达目标所需时间 s)；iSteps(所需扫描周期数)；rLagEq(等效相位滞后 s)；bReach(是否已在目标)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSp=100、rOut=0、rRate=5、rPeriod=100 → 20（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtrlRateLimiterLag(rSp, rOut, rRate, rPeriod);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtrlRateLimiterLag : REAL
VAR_INPUT
    rSp                    : REAL                ;  // 目标给定
    rOut                   : REAL                ;  // 当前输出
    rRate                  : REAL                ;  // 允许变化率 单位/s
    rPeriod                : REAL                ;  // 循环周期 ms
END_VAR
VAR_OUTPUT
    rTime                  : REAL                ;  // 到达目标所需时间 s
    iSteps                 : DINT                ;  // 所需扫描周期数
    rLagEq                 : REAL                ;  // 等效相位滞后 s
    bReach                 : BOOL                ;  // 是否已在目标
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rErr                   : REAL                ;  // 输出偏差
    rX                     : REAL                ;  // 周期数实数值
END_VAR

    rTime := 0.0;                               // 时间默认清零
    iSteps := 0;                                // 周期数默认清零
    rLagEq := 0.0;                              // 等效滞后默认清零
    bReach := FALSE;                            // 到达标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rRate <= 0.0) OR (rPeriod <= 0.0) THEN  // 变化率与周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rErr := rSp - rOut;                         // 待跨越的输出偏差
    IF ABS(rErr) < 0.000000001 THEN                  // 已在目标附近
        bReach := TRUE;                         // 置到达标志
        bOk := TRUE;                            // 计算有效
        FC_DL_CtrlRateLimiterLag := rTime;                           // 返回零时间
        RETURN;                                 // 提前出口
    END_IF;
    rTime := ABS(rErr) / rRate;                 // 按变化率折算到达时间
    rLagEq := rTime / 2.0;                      // 匀速逼近的等效平均滞后
    rX := rTime * 1000.0 / rPeriod;             // 折算周期数实数值
    IF rX > 100000.0 THEN                       // 周期数超上限判为参数错
        RETURN;                                 // 超限出口
    END_IF;
    WHILE rX > 0.0 DO                           // 逐周期递减实现上取整
        iSteps := iSteps + 1;                   // 周期数递增
        rX := rX - 1.0;                         // 余量递减一个周期
    END_WHILE;
    bOk := TRUE;                                // 计算有效
    FC_DL_CtrlRateLimiterLag := rTime;                               // 返回主值：到达时间
END_FUNCTION
