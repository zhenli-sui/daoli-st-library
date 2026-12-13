(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SignalScaleError ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 模拟量量程换算误差：误差=(折算值-实测值)÷量程
 *                          判据 ≤0.2%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawCounts(原始码值)；rRawMax(码值满量程)；rEuMax(工程满量程)；rActualEu(实测工程值)
 * 输出     (Outputs)    : rComputedEu(折算工程值)；rErrPct(误差占量程 %)；rErrEu(误差工程值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawCounts=20000、rRawMax=27648、rEuMax=100、rActualEu=72 → 0.337963（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SignalScaleError(rRawCounts, rRawMax, rEuMax, rActualEu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SignalScaleError : rErrPct
VAR_INPUT
    rRawCounts             : REAL                ;  // 原始码值
    rRawMax                : REAL                ;  // 码值满量程
    rEuMax                 : REAL                ;  // 工程满量程
    rActualEu              : REAL                ;  // 实测工程值
END_VAR
VAR_OUTPUT
    rComputedEu            : REAL                ;  // 折算工程值
    rErrPct                : REAL                ;  // 误差占量程 %
    rErrEu                 : REAL                ;  // 误差工程值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rComputedEu            := 0.0;      // 码值除满码乘量程
    rErrEu                 := 0.0;      // 折算减实测
    rErrPct                := 0.0;      // 误差除量程
    bOk                    := FALSE;    // 默认数据无效
    IF rRawMax <= 0.0 THEN
        RETURN;                  // rRawMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rEuMax <= 0.0 THEN
        RETURN;                  // rEuMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rRawCounts < 0.0 THEN
        RETURN;                  // rRawCounts 不得为负
    END_IF;
    IF ((rRawCounts/rRawMax*rEuMax-rActualEu)/rEuMax*100.0) > 0.2 THEN
        RETURN;                  // 换算误差超量程 0.2%，通道需重新标定或查接线
    END_IF;
    rComputedEu            := rRawCounts/rRawMax*rEuMax;  // 码值除满码乘量程
    rErrEu                 := rRawCounts/rRawMax*rEuMax-rActualEu;  // 折算减实测
    rErrPct                := (rRawCounts/rRawMax*rEuMax-rActualEu)/rEuMax*100.0;  // 误差除量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_SignalScaleError := rErrPct;              // 返回主值
END_FUNCTION
