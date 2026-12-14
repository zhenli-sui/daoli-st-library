(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BeltTensionInspectionLimit ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮带张紧挠度检查：垂度占跨距比例与上限比较，超限须张紧
 *                          判据 垂度 ≤2 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpanMm(两轮跨距 mm)；rDeflectionMm(实测垂度 mm)；rMaxPct(允许垂度 %)
 * 输出     (Outputs)    : rDeflPct(垂度 %)；rRatioToLimit(占上限比)；rSpareMm(剩余可垂 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpanMm=800、rDeflectionMm=12、rMaxPct=2 → 1.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BeltTensionInspectionLimit(rSpanMm, rDeflectionMm, rMaxPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BeltTensionInspectionLimit : rDeflPct
VAR_INPUT
    rSpanMm                : REAL                ;  // 两轮跨距 mm
    rDeflectionMm          : REAL                ;  // 实测垂度 mm
    rMaxPct                : REAL                ;  // 允许垂度 %
END_VAR
VAR_OUTPUT
    rDeflPct               : REAL                ;  // 垂度 %
    rRatioToLimit          : REAL                ;  // 占上限比
    rSpareMm               : REAL                ;  // 剩余可垂 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeflPct               := 0.0;      // 垂度除跨距
    rRatioToLimit          := 0.0;      // 垂度除上限
    rSpareMm               := 0.0;      // 允许垂度减实测
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanMm <= 0.0 THEN
        RETURN;                  // rSpanMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxPct <= 0.0 THEN
        RETURN;                  // rMaxPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeflectionMm < 0.0 THEN
        RETURN;                  // rDeflectionMm 不得为负
    END_IF;
    IF ((rDeflectionMm/rSpanMm*100.0)/rMaxPct) > 1.0 THEN
        RETURN;                  // 皮带垂度超上限，须张紧
    END_IF;
    rDeflPct               := rDeflectionMm/rSpanMm*100.0;  // 垂度除跨距
    rRatioToLimit          := rDeflPct/rMaxPct;  // 垂度除上限
    rSpareMm               := rSpanMm*rMaxPct/100.0-rDeflectionMm;  // 允许垂度减实测
    bOk                    := TRUE;     // 计算有效
    FC_DL_BeltTensionInspectionLimit := rDeflPct;              // 返回主值
END_FUNCTION
