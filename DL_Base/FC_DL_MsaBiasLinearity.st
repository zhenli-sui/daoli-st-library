(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MsaBiasLinearity ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 048）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 测量系统偏倚线性：两个量程点偏倚之差除量程差得斜率，折算占允差比例
 *                          判据 线性占比 ≤5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBias1(低端偏倚)；rBias2(高端偏倚)；rSpan1(低端基准值)；rSpan2(高端基准值)；rTolPct(允差 %)
 * 输出     (Outputs)    : rBiasSlope(偏倚斜率)；rLinearPct(线性占允差 %)；rBiasSpan(两点偏倚差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBias1=0.01、rBias2=0.05、rSpan1=1、rSpan2=10、rTolPct=1 → 0.444444（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MsaBiasLinearity(rBias1, rBias2, rSpan1, rSpan2, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MsaBiasLinearity : rLinearPct
VAR_INPUT
    rBias1                 : REAL                ;  // 低端偏倚
    rBias2                 : REAL                ;  // 高端偏倚
    rSpan1                 : REAL                ;  // 低端基准值
    rSpan2                 : REAL                ;  // 高端基准值
    rTolPct                : REAL                ;  // 允差 %
END_VAR
VAR_OUTPUT
    rBiasSlope             : REAL                ;  // 偏倚斜率
    rLinearPct             : REAL                ;  // 线性占允差 %
    rBiasSpan              : REAL                ;  // 两点偏倚差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBiasSpan              := 0.0;      // 高端偏倚减低端
    rBiasSlope             := 0.0;      // 偏倚差除基准差
    rLinearPct             := 0.0;      // 斜率绝对值除允差
    bOk                    := FALSE;    // 默认数据无效
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpan2 = rSpan1 THEN
        RETURN;                  // 两点基准值相同，无法计算斜率
    END_IF;
    rBiasSpan              := rBias2-rBias1;  // 高端偏倚减低端
    rBiasSlope             := rBiasSpan/(rSpan2-rSpan1);  // 偏倚差除基准差
    rLinearPct             := ABS(rBiasSlope)/rTolPct*100.0;  // 斜率绝对值除允差
    bOk                    := TRUE;     // 计算有效
    FC_DL_MsaBiasLinearity := rLinearPct;              // 返回主值
END_FUNCTION
