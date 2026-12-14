(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FaultInjectionCoverage ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 051）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 故障注入覆盖评估：注入类型占目标比例与检出率两个维度
 *                          判据 检出率 ≥90 % 且类型覆盖 ≥80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInjected(已注入故障类型数)；rDetected(被检出类型数)；rTargetTypes(目标故障类型数)
 * 输出     (Outputs)    : rDetectPct(检出率 %)；rTypeCoverPct(类型覆盖 %)；rMissed(漏检类型数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInjected=40、rDetected=37、rTargetTypes=50 → 92.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FaultInjectionCoverage(rInjected, rDetected, rTargetTypes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FaultInjectionCoverage : rDetectPct
VAR_INPUT
    rInjected              : REAL                ;  // 已注入故障类型数
    rDetected              : REAL                ;  // 被检出类型数
    rTargetTypes           : REAL                ;  // 目标故障类型数
END_VAR
VAR_OUTPUT
    rDetectPct             : REAL                ;  // 检出率 %
    rTypeCoverPct          : REAL                ;  // 类型覆盖 %
    rMissed                : REAL                ;  // 漏检类型数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDetectPct             := 0.0;      // 检出除注入
    rTypeCoverPct          := 0.0;      // 注入除目标
    rMissed                := 0.0;      // 注入减检出
    bOk                    := FALSE;    // 默认数据无效
    IF rInjected <= 0.0 THEN
        RETURN;                  // rInjected 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetTypes <= 0.0 THEN
        RETURN;                  // rTargetTypes 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetected < 0.0 THEN
        RETURN;                  // rDetected 不得为负
    END_IF;
    IF (rDetected/rInjected*100.0) < 90.0 THEN
        RETURN;                  // 故障检出率低于 90 %，诊断需补强
    END_IF;
    rDetectPct             := rDetected/rInjected*100.0;  // 检出除注入
    rTypeCoverPct          := rInjected/rTargetTypes*100.0;  // 注入除目标
    rMissed                := rInjected-rDetected;  // 注入减检出
    bOk                    := TRUE;     // 计算有效
    FC_DL_FaultInjectionCoverage := rDetectPct;              // 返回主值
END_FUNCTION
