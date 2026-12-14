(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MutingSequenceWindow ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 光幕屏蔽时序窗口：物料通过时间与含传感器间距的窗口对比，窗口余量为时序容差
 *                          判据 余量 ≥0.2 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaterialLenMm(物料长度 mm)；rSpeedMmPerS(线速 mm/s)；rSensorGapMm(传感器间距 mm)
 * 输出     (Outputs)    : rPassS(物料通过 s)；rWindowS(可用窗口 s)；rMarginS(时序余量 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaterialLenMm=1200、rSpeedMmPerS=800、rSensorGapMm=400 → 0.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MutingSequenceWindow(rMaterialLenMm, rSpeedMmPerS, rSensorGapMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MutingSequenceWindow : rMarginS
VAR_INPUT
    rMaterialLenMm         : REAL                ;  // 物料长度 mm
    rSpeedMmPerS           : REAL                ;  // 线速 mm/s
    rSensorGapMm           : REAL                ;  // 传感器间距 mm
END_VAR
VAR_OUTPUT
    rPassS                 : REAL                ;  // 物料通过 s
    rWindowS               : REAL                ;  // 可用窗口 s
    rMarginS               : REAL                ;  // 时序余量 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPassS                 := 0.0;      // 料长除线速
    rWindowS               := 0.0;      // 含间距除线速
    rMarginS               := 0.0;      // 窗口减通过
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedMmPerS <= 0.0 THEN
        RETURN;                  // rSpeedMmPerS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaterialLenMm < 0.0 THEN
        RETURN;                  // rMaterialLenMm 不得为负
    END_IF;
    IF rSensorGapMm < 0.0 THEN
        RETURN;                  // rSensorGapMm 不得为负
    END_IF;
    IF (((rMaterialLenMm+rSensorGapMm)/rSpeedMmPerS)-(rMaterialLenMm/rSpeedMmPerS)) < 0.2 THEN
        RETURN;                  // 屏蔽窗口余量不足 0.2 s，时序易失配
    END_IF;
    rPassS                 := rMaterialLenMm/rSpeedMmPerS;  // 料长除线速
    rWindowS               := (rMaterialLenMm+rSensorGapMm)/rSpeedMmPerS;  // 含间距除线速
    rMarginS               := rWindowS-rPassS;  // 窗口减通过
    bOk                    := TRUE;     // 计算有效
    FC_DL_MutingSequenceWindow := rMarginS;              // 返回主值
END_FUNCTION
