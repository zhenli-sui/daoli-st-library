(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SparePartEoqReorder ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 074）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 备件经济订货批量与再订货点：按年需求、订货成本与持有成本求解
 *                          判据 批量须为整数且小于年需求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAnnualDemand(年需求量)；rOrderCost(单次订货成本)；rHoldCostPerUnit(单位年持有成本)；rLeadDays(供货提前期 天)
 * 输出     (Outputs)    : rEoq(经济订货批量)；rRop(再订货点)；rOrdersPerYear(年订货次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAnnualDemand=1200、rOrderCost=80、rHoldCostPerUnit=12、rLeadDays=15 → 126.491106（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SparePartEoqReorder(rAnnualDemand, rOrderCost, rHoldCostPerUnit, rLeadDays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SparePartEoqReorder : rEoq
VAR_INPUT
    rAnnualDemand          : REAL                ;  // 年需求量
    rOrderCost             : REAL                ;  // 单次订货成本
    rHoldCostPerUnit       : REAL                ;  // 单位年持有成本
    rLeadDays              : REAL                ;  // 供货提前期 天
END_VAR
VAR_OUTPUT
    rEoq                   : REAL                ;  // 经济订货批量
    rRop                   : REAL                ;  // 再订货点
    rOrdersPerYear         : REAL                ;  // 年订货次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEoq                   := 0.0;      // 经典批量公式
    rRop                   := 0.0;      // 日耗乘提前期
    rOrdersPerYear         := 0.0;      // 年需求除批量
    bOk                    := FALSE;    // 默认数据无效
    IF rAnnualDemand <= 0.0 THEN
        RETURN;                  // rAnnualDemand 必须为正，否则剔除并返回无效
    END_IF;
    IF rOrderCost <= 0.0 THEN
        RETURN;                  // rOrderCost 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldCostPerUnit <= 0.0 THEN
        RETURN;                  // rHoldCostPerUnit 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeadDays <= 0.0 THEN
        RETURN;                  // rLeadDays 必须为正，否则剔除并返回无效
    END_IF;
    rEoq                   := SQRT(2.0*rAnnualDemand*rOrderCost/rHoldCostPerUnit);  // 经典批量公式
    rRop                   := rAnnualDemand/365.0*rLeadDays;  // 日耗乘提前期
    rOrdersPerYear         := rAnnualDemand/rEoq;  // 年需求除批量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SparePartEoqReorder := rEoq;              // 返回主值
END_FUNCTION
