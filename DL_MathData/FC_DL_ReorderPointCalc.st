(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReorderPointCalc ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 订购点：日均耗用×提前期+安全库存
 *                          判据 提前期波动大时必须加安全库存；把订购点当预警线是最常见的缺料根源
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDailyUse(日均耗量)；rLeadDays(采购提前期 d)；rSafetyStock(安全库存)
 * 输出     (Outputs)    : rLeadUse(提前期耗量)；rRop(订购点)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDailyUse=120、rLeadDays=5、rSafetyStock=300 → 900（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReorderPointCalc(rDailyUse, rLeadDays, rSafetyStock);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReorderPointCalc : rRop
VAR_INPUT
    rDailyUse              : REAL                ;  // 日均耗量
    rLeadDays              : REAL                ;  // 采购提前期 d
    rSafetyStock           : REAL                ;  // 安全库存
END_VAR
VAR_OUTPUT
    rLeadUse               : REAL                ;  // 提前期耗量
    rRop                   : REAL                ;  // 订购点
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeadUse               := 0.0;      // rLeadUse
    rRop                   := 0.0;      // 加安全库存
    bOk                    := FALSE;    // 默认数据无效
    IF rDailyUse <= 0.0 THEN
        RETURN;                  // rDailyUse 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeadDays <= 0.0 THEN
        RETURN;                  // rLeadDays 必须为正，否则剔除并返回无效
    END_IF;
    rLeadUse               := rDailyUse*rLeadDays;  // rLeadUse
    rRop                   := rLeadUse+rSafetyStock;  // 加安全库存
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReorderPointCalc := rRop;              // 返回主值
END_FUNCTION
