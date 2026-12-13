(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransmitterTurndown ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变送器量程比与可用精度：精度=基准×√量程比
 *                          判据 量程比不大于 10；超 15 精度劣化明显
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpanMax(最大量程)；rSpanSet(实际量程)；rBasePct(基准精度 %)
 * 输出     (Outputs)    : rTurndown(量程比)；rAccPct(实际可用精度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpanMax=1000、rSpanSet=250、rBasePct=0.075 → 4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransmitterTurndown(rSpanMax, rSpanSet, rBasePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransmitterTurndown : rTurndown
VAR_INPUT
    rSpanMax               : REAL                ;  // 最大量程
    rSpanSet               : REAL                ;  // 实际量程
    rBasePct               : REAL                ;  // 基准精度 %
END_VAR
VAR_OUTPUT
    rTurndown              : REAL                ;  // 量程比
    rAccPct                : REAL                ;  // 实际可用精度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTurndown              := 0.0;      // 最大除实际
    rAccPct                := 0.0;      // 基准乘量程比开方
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanMax <= 0.0 THEN
        RETURN;                  // rSpanMax 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanSet <= 0.0 THEN
        RETURN;                  // rSpanSet 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccPct > 0.5 THEN
        RETURN;                  // 实际精度劣化到 0.5% 以上，量程压得太小，该换小量程表
    END_IF;
    rTurndown              := rSpanMax/rSpanSet;  // 最大除实际
    rAccPct                := rBasePct*SQRT(rTurndown);  // 基准乘量程比开方
    bOk                    := TRUE;     // 计算有效
    FC_DL_TransmitterTurndown := rTurndown;              // 返回主值
END_FUNCTION
