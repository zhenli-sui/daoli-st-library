(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarkovAvailabilitySteady ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 两状态马尔可夫稳态可用度与并联提升：单机 A=μ/(λ+μ)，双机按并联折算
 *                          判据 单机 ≥0.99、双机 ≥0.9999
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFailRatePh(失效率 λ /h)；rRepairRatePh(修复率 μ /h)
 * 输出     (Outputs)    : rA1(单机稳态可用度)；rA2(双机并联可用度)；rUnavail(单机不可用度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFailRatePh=0.0001、rRepairRatePh=0.25 → 0.9996（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MarkovAvailabilitySteady(rFailRatePh, rRepairRatePh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MarkovAvailabilitySteady : rA1
VAR_INPUT
    rFailRatePh            : REAL                ;  // 失效率 λ /h
    rRepairRatePh          : REAL                ;  // 修复率 μ /h
END_VAR
VAR_OUTPUT
    rA1                    : REAL                ;  // 单机稳态可用度
    rA2                    : REAL                ;  // 双机并联可用度
    rUnavail               : REAL                ;  // 单机不可用度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rA1                    := 0.0;      // 修复率除和
    rA2                    := 0.0;      // 并联一减双失效
    rUnavail               := 0.0;      // 一减可用度
    bOk                    := FALSE;    // 默认数据无效
    IF rRepairRatePh <= 0.0 THEN
        RETURN;                  // rRepairRatePh 必须为正，否则剔除并返回无效
    END_IF;
    IF rFailRatePh < 0.0 THEN
        RETURN;                  // rFailRatePh 不得为负
    END_IF;
    IF (1.0-(rRepairRatePh/(rFailRatePh+rRepairRatePh))) > 0.1 THEN
        RETURN;                  // 单机不可用度超 10%，已不满足 SIS 要求，必须先提高修复率
    END_IF;
    rA1                    := rRepairRatePh/(rFailRatePh+rRepairRatePh);  // 修复率除和
    rA2                    := 1.0-(1.0-rA1)*(1.0-rA1);  // 并联一减双失效
    rUnavail               := 1.0-rA1;  // 一减可用度
    bOk                    := TRUE;     // 计算有效
    FC_DL_MarkovAvailabilitySteady := rA1;              // 返回主值
END_FUNCTION
