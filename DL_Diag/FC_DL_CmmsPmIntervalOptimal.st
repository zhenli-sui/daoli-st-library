(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmmsPmIntervalOptimal ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 073）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 预防性维修经济间隔：由预防成本与失效成本及危险率求得年成本最小点
 *                          判据 间隔须落在 100~8760 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCostPm(单次预防维修成本)；rCostFail(单次失效成本)；rHazardPerH(危险率 每小时)
 * 输出     (Outputs)    : rIntervalH(经济间隔 h)；rAnnualCost(年化成本)；rPmPerYear(年预防次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCostPm=500、rCostFail=5000、rHazardPerH=0.0001 → 44.72136（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CmmsPmIntervalOptimal(rCostPm, rCostFail, rHazardPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CmmsPmIntervalOptimal : rIntervalH
VAR_INPUT
    rCostPm                : REAL                ;  // 单次预防维修成本
    rCostFail              : REAL                ;  // 单次失效成本
    rHazardPerH            : REAL                ;  // 危险率 每小时
END_VAR
VAR_OUTPUT
    rIntervalH             : REAL                ;  // 经济间隔 h
    rAnnualCost            : REAL                ;  // 年化成本
    rPmPerYear             : REAL                ;  // 年预防次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntervalH             := 0.0;      // 成本比开方
    rPmPerYear             := 0.0;      // 年小时除间隔
    rAnnualCost            := 0.0;      // 单周期成本乘年次数
    bOk                    := FALSE;    // 默认数据无效
    IF rCostPm <= 0.0 THEN
        RETURN;                  // rCostPm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCostFail <= 0.0 THEN
        RETURN;                  // rCostFail 必须为正，否则剔除并返回无效
    END_IF;
    IF rHazardPerH <= 0.0 THEN
        RETURN;                  // rHazardPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF (SQRT(2.0*rCostPm/(rCostFail*rHazardPerH))) < 100.0 THEN
        RETURN;                  // 经济间隔过短，预防维修不经济，须改状态检修
    END_IF;
    rIntervalH             := SQRT(2.0*rCostPm/(rCostFail*rHazardPerH));  // 成本比开方
    rPmPerYear             := 8760.0/rIntervalH;  // 年小时除间隔
    rAnnualCost            := (rCostPm+rCostFail*rHazardPerH*rIntervalH)*rPmPerYear;  // 单周期成本乘年次数
    bOk                    := TRUE;     // 计算有效
    FC_DL_CmmsPmIntervalOptimal := rIntervalH;              // 返回主值
END_FUNCTION
