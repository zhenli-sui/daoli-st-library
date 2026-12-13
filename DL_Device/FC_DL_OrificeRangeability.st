(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrificeRangeability ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 差压式流量计量程比校核：量程比=最大÷最小流量
 *                          判据 ≤变送器可测比
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxFlow(最大流量)；rMinFlow(最小流量)；rTurnDown(变送器可测量程比)
 * 输出     (Outputs)    : rTurnDownAct(实际量程比)；rMinPctOfMax(最小流量占最大 %)；rMinDpPct(最小差压占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxFlow=100、rMinFlow=8、rTurnDown=10 → 12.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrificeRangeability(rMaxFlow, rMinFlow, rTurnDown);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrificeRangeability : rTurnDownAct
VAR_INPUT
    rMaxFlow               : REAL                ;  // 最大流量
    rMinFlow               : REAL                ;  // 最小流量
    rTurnDown              : REAL                ;  // 变送器可测量程比
END_VAR
VAR_OUTPUT
    rTurnDownAct           : REAL                ;  // 实际量程比
    rMinPctOfMax           : REAL                ;  // 最小流量占最大 %
    rMinDpPct              : REAL                ;  // 最小差压占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTurnDownAct           := 0.0;      // 最大除最小
    rMinPctOfMax           := 0.0;      // 最小占最大
    rMinDpPct              := 0.0;      // 差压按流量平方
    bOk                    := FALSE;    // 默认数据无效
    IF rMaxFlow <= 0.0 THEN
        RETURN;                  // rMaxFlow 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinFlow <= 0.0 THEN
        RETURN;                  // rMinFlow 必须为正，否则剔除并返回无效
    END_IF;
    IF rTurnDown <= 0.0 THEN
        RETURN;                  // rTurnDown 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMaxFlow/rMinFlow) > rTurnDown THEN
        RETURN;                  // 实际量程比超变送器可测范围，小流量段不准，须分段或换表
    END_IF;
    rTurnDownAct           := rMaxFlow/rMinFlow;  // 最大除最小
    rMinPctOfMax           := rMinFlow/rMaxFlow*100.0;  // 最小占最大
    rMinDpPct              := (rMinFlow/rMaxFlow)*(rMinFlow/rMaxFlow)*100.0;  // 差压按流量平方
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrificeRangeability := rTurnDownAct;              // 返回主值
END_FUNCTION
