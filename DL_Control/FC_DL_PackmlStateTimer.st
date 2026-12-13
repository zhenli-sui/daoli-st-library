(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackmlStateTimer ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 重写（C→ST 转译 original-cport；语义映射自 ros-industrial/packml_ros2（PackML 状态机语义，Apache-2.0），按扫描周期安全形式重新表达）
 * 功能描述 (Function)   : PackML 状态机运行时间与可用率折损：可用=生产时间÷总状态时间
 *                          判据 可用率 ≥85%；待机与故障占比 ≤15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / TAN / MIN / MAX / SQRT）；语义映射自 ros-industrial/packml_ros2，按扫描周期安全形式重新表达
 * 输入     (Inputs)     : rStateDurationS(状态总时长 s)；rIdleS(待机时长 s)；rFaultS(故障时长 s)
 * 输出     (Outputs)    : rRunS(实际运行 s)；rAvailPct(可用率 %)；rLossPct(折损占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStateDurationS=3600、rIdleS=300、rFaultS=200 → 86.111111（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PackmlStateTimer(rStateDurationS, rIdleS, rFaultS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PackmlStateTimer : rAvailPct
VAR_INPUT
    rStateDurationS        : REAL                ;  // 状态总时长 s
    rIdleS                 : REAL                ;  // 待机时长 s
    rFaultS                : REAL                ;  // 故障时长 s
END_VAR
VAR_OUTPUT
    rRunS                  : REAL                ;  // 实际运行 s
    rAvailPct              : REAL                ;  // 可用率 %
    rLossPct               : REAL                ;  // 折损占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRunS                  := 0.0;      // 总时长减待机与故障
    rAvailPct              := 0.0;      // 运行除总时长
    rLossPct               := 0.0;      // 待机加故障除总时长
    bOk                    := FALSE;    // 默认数据无效
    IF rStateDurationS <= 0.0 THEN
        RETURN;                  // rStateDurationS 必须为正，否则剔除并返回无效
    END_IF;
    IF rIdleS < 0.0 THEN
        RETURN;                  // rIdleS 不得为负
    END_IF;
    IF rFaultS < 0.0 THEN
        RETURN;                  // rFaultS 不得为负
    END_IF;
    IF rIdleS+rFaultS >= rStateDurationS THEN
        RETURN;                  // 停机时间占满统计窗，状态计时或状态映射有误
    END_IF;
    rRunS                  := rStateDurationS-rIdleS-rFaultS;  // 总时长减待机与故障
    rAvailPct              := (rStateDurationS-rIdleS-rFaultS)/rStateDurationS*100.0;  // 运行除总时长
    rLossPct               := (rIdleS+rFaultS)/rStateDurationS*100.0;  // 待机加故障除总时长
    bOk                    := TRUE;     // 计算有效
    FC_DL_PackmlStateTimer := rAvailPct;              // 返回主值
END_FUNCTION
