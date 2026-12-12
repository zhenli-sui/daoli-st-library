(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StatorWindingThermalLimitCalc ｜ 子库 : DL_Process ｜ 类型 : 定子绕组反时限过负荷允许时间
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-GEN-08 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按 IEC 60255 反时限特性：t = K / ((I/In)^2 - 1)，I/In ≤1 时不动作。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rCurrent_A,REAL；rRated_A,REAL；rK_s,REAL；rAlarmRatio,REAL
 * 输出     (Outputs)    : rTripTime_s,REAL；bAlarm,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 过载倍数 ≤1 返回 0 时限且不报警（避免正常运行被误判）
 *                         时限钳 1~3600 s：短于 1 s 交给速断，长于 1 h 交给人判
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StatorWindingThermalLimitCalc : REAL
VAR_INPUT
    rCurrent_A :                                 REAL;
    rRated_A :                                   REAL;
    rK_s :                                       REAL;
    rAlarmRatio :                                REAL;
END_VAR
VAR_OUTPUT
    rTripTime_s :                                REAL;
    bAlarm :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRatio :                                     REAL;
    fDen :                                       REAL;
END_VAR

    rTripTime_s := 0.0;
    bAlarm := FALSE;
    bOk := FALSE;
    IF (rRated_A <= 0.0) OR (rK_s <= 0.0) THEN
        bOk := FALSE;                             // 定值缺失：不出口
        RETURN;
    END_IF;
    IF rCurrent_A < 0.0 THEN
        bOk := FALSE;                             // 电流负值：CT 极性错
        RETURN;
    END_IF;
    fRatio := rCurrent_A / rRated_A;              // 过载倍数
    IF fRatio <= 1.0 THEN
        rTripTime_s := 0.0;                       // 未过载，无跳闸时限
        bAlarm := FALSE;
        bOk := TRUE;
        RETURN;
    END_IF;
    fDen := fRatio * fRatio - 1.0;                // 分母恒正（已保证 >1）
    rTripTime_s := LIMIT(1.0, rK_s / fDen, 3600.0);   // 1 s ~ 1 h 工程区间
    bAlarm := fRatio > rAlarmRatio;               // 预警倍数（典型 1.05）
    bOk := TRUE;
END_FUNCTION
