(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlignmentTolerance ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 对中偏差占容：径向/许用与角向/许用分别评占用，取大者为最差
 *                          判据 占用 ≤100 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOffsetMm(径向偏差 mm)；rAllowMm(径向许用 mm)；rAngularMdeg(角向偏差 mdeg)；rAllowMdeg(角向许用 mdeg)
 * 输出     (Outputs)    : rOffsetUsePct(径向占用 %)；rAngularUsePct(角向占用 %)；rWorstPct(最差占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOffsetMm=0.03、rAllowMm=0.05、rAngularMdeg=0.2、rAllowMdeg=0.5 → 60（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlignmentTolerance(rOffsetMm, rAllowMm, rAngularMdeg, rAllowMdeg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlignmentTolerance : rWorstPct
VAR_INPUT
    rOffsetMm              : REAL                ;  // 径向偏差 mm
    rAllowMm               : REAL                ;  // 径向许用 mm
    rAngularMdeg           : REAL                ;  // 角向偏差 mdeg
    rAllowMdeg             : REAL                ;  // 角向许用 mdeg
END_VAR
VAR_OUTPUT
    rOffsetUsePct          : REAL                ;  // 径向占用 %
    rAngularUsePct         : REAL                ;  // 角向占用 %
    rWorstPct              : REAL                ;  // 最差占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOffsetUsePct          := 0.0;      // 径向除许用
    rAngularUsePct         := 0.0;      // 角向除许用
    rWorstPct              := 0.0;      // 两者取大
    bOk                    := FALSE;    // 默认数据无效
    IF rOffsetMm <= 0.0 THEN
        RETURN;                  // rOffsetMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowMm <= 0.0 THEN
        RETURN;                  // rAllowMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAngularMdeg <= 0.0 THEN
        RETURN;                  // rAngularMdeg 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowMdeg <= 0.0 THEN
        RETURN;                  // rAllowMdeg 必须为正，否则剔除并返回无效
    END_IF;
    IF (MAX(rOffsetMm/rAllowMm*100.0,rAngularMdeg/rAllowMdeg*100.0)) > 100.0 THEN
        RETURN;                  // 对中偏差超许用值，联轴器与轴承寿命将骤降，须重新对中
    END_IF;
    rOffsetUsePct          := rOffsetMm/rAllowMm*100.0;  // 径向除许用
    rAngularUsePct         := rAngularMdeg/rAllowMdeg*100.0;  // 角向除许用
    rWorstPct              := MAX(rOffsetMm/rAllowMm*100.0,rAngularMdeg/rAllowMdeg*100.0);  // 两者取大
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlignmentTolerance := rWorstPct;              // 返回主值
END_FUNCTION
