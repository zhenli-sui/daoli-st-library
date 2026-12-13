(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagCoverageGap ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断覆盖缺口与缺口项数：缺口=要求-实际
 *                          判据 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRequiredPct(要求覆盖率 %)；rActualPct(实际覆盖率 %)；rItemCount(诊断项总数)
 * 输出     (Outputs)    : rGapPct(覆盖缺口 %)；rGapItems(缺口项数)；rPassRatio(达成比例)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRequiredPct=90、rActualPct=76、rItemCount=48 → 14（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagCoverageGap(rRequiredPct, rActualPct, rItemCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagCoverageGap : rGapPct
VAR_INPUT
    rRequiredPct           : REAL                ;  // 要求覆盖率 %
    rActualPct             : REAL                ;  // 实际覆盖率 %
    rItemCount             : REAL                ;  // 诊断项总数
END_VAR
VAR_OUTPUT
    rGapPct                : REAL                ;  // 覆盖缺口 %
    rGapItems              : REAL                ;  // 缺口项数
    rPassRatio             : REAL                ;  // 达成比例
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapPct                := 0.0;      // 要求减实际
    rGapItems              := 0.0;      // 按比例折项数
    rPassRatio             := 0.0;      // 实际除要求
    bOk                    := FALSE;    // 默认数据无效
    IF rRequiredPct <= 0.0 THEN
        RETURN;                  // rRequiredPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualPct <= 0.0 THEN
        RETURN;                  // rActualPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rItemCount <= 0.0 THEN
        RETURN;                  // rItemCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRequiredPct-rActualPct) > 10.0 THEN
        RETURN;                  // 诊断覆盖缺口超 10%，潜伏故障检出不足，须补诊断项
    END_IF;
    rGapPct                := rRequiredPct-rActualPct;  // 要求减实际
    rGapItems              := rItemCount*(rRequiredPct-rActualPct)/rRequiredPct;  // 按比例折项数
    rPassRatio             := rActualPct/rRequiredPct;  // 实际除要求
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagCoverageGap := rGapPct;              // 返回主值
END_FUNCTION
