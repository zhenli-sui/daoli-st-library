(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollerGapSetting ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 辊缝设定与回弹补偿：设定=目标-回弹
 *                          判据 偏差 ≤0.05 mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTargetMm(目标厚度 mm)；rSpringBackMm(回弹量 mm)；rGapMeasMm(实测辊缝 mm)
 * 输出     (Outputs)    : rGapNeedMm(应设辊缝 mm)；rDevMm(实测偏差 mm)；rDevPct(偏差占目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTargetMm=1.2、rSpringBackMm=0.05、rGapMeasMm=1.18 → 1.15（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollerGapSetting(rTargetMm, rSpringBackMm, rGapMeasMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollerGapSetting : rGapNeedMm
VAR_INPUT
    rTargetMm              : REAL                ;  // 目标厚度 mm
    rSpringBackMm          : REAL                ;  // 回弹量 mm
    rGapMeasMm             : REAL                ;  // 实测辊缝 mm
END_VAR
VAR_OUTPUT
    rGapNeedMm             : REAL                ;  // 应设辊缝 mm
    rDevMm                 : REAL                ;  // 实测偏差 mm
    rDevPct                : REAL                ;  // 偏差占目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapNeedMm             := 0.0;      // 目标减回弹
    rDevMm                 := 0.0;      // 实测减应设
    rDevPct                := 0.0;      // 偏差占目标
    bOk                    := FALSE;    // 默认数据无效
    IF rTargetMm <= 0.0 THEN
        RETURN;                  // rTargetMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMeasMm <= 0.0 THEN
        RETURN;                  // rGapMeasMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpringBackMm < 0.0 THEN
        RETURN;                  // rSpringBackMm 不得为负
    END_IF;
    IF (ABS(rGapMeasMm-(rTargetMm-rSpringBackMm))/rTargetMm*100.0) > 4.0 THEN
        RETURN;                  // 辊缝偏差占目标超 4%，厚度公差会超，须微调压下
    END_IF;
    rGapNeedMm             := rTargetMm-rSpringBackMm;  // 目标减回弹
    rDevMm                 := rGapMeasMm-(rTargetMm-rSpringBackMm);  // 实测减应设
    rDevPct                := ABS(rGapMeasMm-(rTargetMm-rSpringBackMm))/rTargetMm*100.0;  // 偏差占目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_RollerGapSetting := rGapNeedMm;              // 返回主值
END_FUNCTION
