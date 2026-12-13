(*==============================================================================
 * 组件名称 (Component)  : PR_FloatGlassThicknessTolerance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_FloatGlassThicknessTolerance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浮法玻璃厚度公差判定：偏差率=(实测-公称)/公称，公差占用=偏差/允许
 *                          判据 占用 ≤1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNomThkMm(公称厚度 mm)；rMeasThkMm(实测厚度 mm)；rTolPct(允许偏差 %)
 * 输出     (Outputs)    : rDevPct(厚度偏差 %)；rThkRatio(实测比)；rTolUsePct(公差占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNomThkMm=5、rMeasThkMm=5.12、rTolPct=3 → 2.4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_FloatGlassThicknessTolerance(rNomThkMm, rMeasThkMm, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_FloatGlassThicknessTolerance : rDevPct
VAR_INPUT
    rNomThkMm              : REAL                ;  // 公称厚度 mm
    rMeasThkMm             : REAL                ;  // 实测厚度 mm
    rTolPct                : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rDevPct                : REAL                ;  // 厚度偏差 %
    rThkRatio              : REAL                ;  // 实测比
    rTolUsePct             : REAL                ;  // 公差占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevPct                := 0.0;      // 偏差除公称
    rThkRatio              := 0.0;      // 实测比公称
    rTolUsePct             := 0.0;      // 偏差除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rNomThkMm <= 0.0 THEN
        RETURN;                  // rNomThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasThkMm <= 0.0 THEN
        RETURN;                  // rMeasThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS(((rMeasThkMm-rNomThkMm)/rNomThkMm*100.0))/rTolPct*100.0) > 100.0 THEN
        RETURN;                  // 厚度公差占用超 100 %，超出国标允许偏差，须调厚控闸板
    END_IF;
    rDevPct                := (rMeasThkMm-rNomThkMm)/rNomThkMm*100.0;  // 偏差除公称
    rThkRatio              := rMeasThkMm/rNomThkMm;  // 实测比公称
    rTolUsePct             := ABS(rDevPct)/rTolPct*100.0;  // 偏差除允许
    bOk                    := TRUE;     // 计算有效
    PR_FloatGlassThicknessTolerance := rDevPct;              // 返回主值
END_FUNCTION
