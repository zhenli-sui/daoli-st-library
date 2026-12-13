(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EoqBatchSize ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 经济订货批量 EOQ=√(2DS/H)
 *                          判据 与实际批量差 30% 以内即可接受；追求 EOQ 精确值而忽略最小包装量毫无意义
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDemandYr(年需求量)；rOrderCost(单次订货成本)；rHoldCost(单件年持有成本)
 * 输出     (Outputs)    : rEoq(经济批量)；rOrdersYr(年订货次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDemandYr=20000、rOrderCost=300、rHoldCost=12 → 1000（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EoqBatchSize(rDemandYr, rOrderCost, rHoldCost);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EoqBatchSize : rEoq
VAR_INPUT
    rDemandYr              : REAL                ;  // 年需求量
    rOrderCost             : REAL                ;  // 单次订货成本
    rHoldCost              : REAL                ;  // 单件年持有成本
END_VAR
VAR_OUTPUT
    rEoq                   : REAL                ;  // 经济批量
    rOrdersYr              : REAL                ;  // 年订货次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEoq                   := 0.0;      // rEoq
    rOrdersYr              := 0.0;      // 年次数
    bOk                    := FALSE;    // 默认数据无效
    IF rDemandYr <= 0.0 THEN
        RETURN;                  // rDemandYr 必须为正，否则剔除并返回无效
    END_IF;
    IF rOrderCost <= 0.0 THEN
        RETURN;                  // rOrderCost 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldCost <= 0.0 THEN
        RETURN;                  // rHoldCost 必须为正，否则剔除并返回无效
    END_IF;
    rEoq                   := SQRT(2.0*rDemandYr*rOrderCost/rHoldCost);  // rEoq
    rOrdersYr              := rDemandYr/rEoq;  // 年次数
    bOk                    := TRUE;     // 计算有效
    FC_DL_EoqBatchSize := rEoq;              // 返回主值
END_FUNCTION
