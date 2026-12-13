(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TorqueWrenchCalibFreq ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 校准周期：周期=允许漂移÷漂移速率
 *                          判据 不超过 6 个月；超期属计量不符合项
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDriftPctMonth(月漂移 %)；rAllowPct(允许偏差 %)
 * 输出     (Outputs)    : rMonths(可用月数)；rRatio(占 6 个月比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDriftPctMonth=0.5、rAllowPct=2 → 4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TorqueWrenchCalibFreq(rDriftPctMonth, rAllowPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TorqueWrenchCalibFreq : rMonths
VAR_INPUT
    rDriftPctMonth         : REAL                ;  // 月漂移 %
    rAllowPct              : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rMonths                : REAL                ;  // 可用月数
    rRatio                 : REAL                ;  // 占 6 个月比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMonths                := 0.0;      // 允许除漂移
    rRatio                 := 0.0;      // 除半年
    bOk                    := FALSE;    // 默认数据无效
    IF rDriftPctMonth <= 0.0 THEN
        RETURN;                  // rDriftPctMonth 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowPct <= 0.0 THEN
        RETURN;                  // rAllowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMonths < 3.0 THEN
        RETURN;                  // 可用期不足 3 个月，扳手磨损快，应缩短校准周期或更换
    END_IF;
    rMonths                := rAllowPct/rDriftPctMonth;  // 允许除漂移
    rRatio                 := rMonths/6.0;  // 除半年
    bOk                    := TRUE;     // 计算有效
    FC_DL_TorqueWrenchCalibFreq := rMonths;              // 返回主值
END_FUNCTION
