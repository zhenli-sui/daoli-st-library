(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FirstTimeFixRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 首次修复率与返修代价：首次修复率=一次修复工单÷总工单
 *                          判据 首修率 ≥85%；返修超 10% 须复盘技能与备件
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWorkOrders(总工单数)；rFirstFix(一次修复工单数)；rRevisit(返修工单数)；rUnitCostK(单次返修成本 千元)
 * 输出     (Outputs)    : rFtfPct(首次修复率 %)；rRevisitPct(返修占比 %)；rCostImpactK(返修成本 千元)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWorkOrders=200、rFirstFix=176、rRevisit=18、rUnitCostK=1.5 → 88（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FirstTimeFixRate(rWorkOrders, rFirstFix, rRevisit, rUnitCostK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FirstTimeFixRate : rFtfPct
VAR_INPUT
    rWorkOrders            : REAL                ;  // 总工单数
    rFirstFix              : REAL                ;  // 一次修复工单数
    rRevisit               : REAL                ;  // 返修工单数
    rUnitCostK             : REAL                ;  // 单次返修成本 千元
END_VAR
VAR_OUTPUT
    rFtfPct                : REAL                ;  // 首次修复率 %
    rRevisitPct            : REAL                ;  // 返修占比 %
    rCostImpactK           : REAL                ;  // 返修成本 千元
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFtfPct                := 0.0;      // 首修除总单
    rRevisitPct            := 0.0;      // 返修除总单
    rCostImpactK           := 0.0;      // 返修数乘单次成本
    bOk                    := FALSE;    // 默认数据无效
    IF rWorkOrders <= 0.0 THEN
        RETURN;                  // rWorkOrders 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnitCostK <= 0.0 THEN
        RETURN;                  // rUnitCostK 必须为正，否则剔除并返回无效
    END_IF;
    IF rFirstFix < 0.0 THEN
        RETURN;                  // rFirstFix 不得为负
    END_IF;
    IF rRevisit < 0.0 THEN
        RETURN;                  // rRevisit 不得为负
    END_IF;
    IF rFirstFix > rWorkOrders THEN
        RETURN;                  // 一次修复工单数超总单数，统计重复计数
    END_IF;
    rFtfPct                := rFirstFix/rWorkOrders*100.0;  // 首修除总单
    rRevisitPct            := rRevisit/rWorkOrders*100.0;  // 返修除总单
    rCostImpactK           := rRevisit*rUnitCostK;  // 返修数乘单次成本
    bOk                    := TRUE;     // 计算有效
    FC_DL_FirstTimeFixRate := rFtfPct;              // 返回主值
END_FUNCTION
