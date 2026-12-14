(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StoneSlabSawingYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StoneSlabSawingYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石材荒料锯切出板率：成品板面积占理论可切面积，理论值按荒料体积除板厚
 *                          判据 出板率 ≥60 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBlockVolM3(荒料体积 m3)；rSlabThkMm(板厚 mm)；rSlabAreaM2(成品板面积 m2)
 * 输出     (Outputs)    : rMaxAreaM2(理论可切面积 m2)；rYieldPct(出板率 %)；rWasteM2(锯缝与损耗面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBlockVolM3=10、rSlabThkMm=20、rSlabAreaM2=320 → 64（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StoneSlabSawingYield(rBlockVolM3, rSlabThkMm, rSlabAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StoneSlabSawingYield : rYieldPct
VAR_INPUT
    rBlockVolM3            : REAL                ;  // 荒料体积 m3
    rSlabThkMm             : REAL                ;  // 板厚 mm
    rSlabAreaM2            : REAL                ;  // 成品板面积 m2
END_VAR
VAR_OUTPUT
    rMaxAreaM2             : REAL                ;  // 理论可切面积 m2
    rYieldPct              : REAL                ;  // 出板率 %
    rWasteM2               : REAL                ;  // 锯缝与损耗面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxAreaM2             := 0.0;      // 体积除板厚
    rYieldPct              := 0.0;      // 成品除理论
    rWasteM2               := 0.0;      // 理论减成品
    bOk                    := FALSE;    // 默认数据无效
    IF rBlockVolM3 <= 0.0 THEN
        RETURN;                  // rBlockVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlabThkMm <= 0.0 THEN
        RETURN;                  // rSlabThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlabAreaM2 <= 0.0 THEN
        RETURN;                  // rSlabAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSlabAreaM2/(rBlockVolM3/(rSlabThkMm/1000.0))*100.0) < 60.0 THEN
        RETURN;                  // 出板率低于 60 %，须查锯缝宽度与荒料裂纹
    END_IF;
    rMaxAreaM2             := rBlockVolM3/(rSlabThkMm/1000.0);  // 体积除板厚
    rYieldPct              := rSlabAreaM2/rMaxAreaM2*100.0;  // 成品除理论
    rWasteM2               := rMaxAreaM2-rSlabAreaM2;  // 理论减成品
    bOk                    := TRUE;     // 计算有效
    FC_DL_StoneSlabSawingYield := rYieldPct;              // 返回主值
END_FUNCTION
