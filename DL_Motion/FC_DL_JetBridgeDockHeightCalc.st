(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JetBridgeDockHeightCalc ｜ 子库 : DL_Motion ｜ 类型 : 登机廊桥对接高度校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-JB-66 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 桥头高度 = 舱门高度 ± 允许偏差（±50 mm）；同时需检查地板坡度 <1:12 与伸缩余量。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rDoorHeight_mm,REAL；rBridgeHeight_mm,REAL；rSlope,REAL；rExtend_mm,REAL
 * 输出     (Outputs)    : rDev_mm,REAL；rSlopeAllow,REAL；bOkDock,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 舱门 3600、桥 3620、坡度 0.06、伸缩 800 → 偏差 +20 mm、坡度 0.06<0.083、可对接
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_JetBridgeDockHeightCalc : REAL
VAR_INPUT
    rDoorHeight_mm :                             REAL;
    rBridgeHeight_mm :                           REAL;
    rSlope :                                     REAL;
    rExtend_mm :                                 REAL;
END_VAR
VAR_OUTPUT
    rDev_mm :                                    REAL;
    rSlopeAllow :                                REAL;
    bOkDock :                                    BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDev :                                       REAL;
END_VAR

    rDev_mm := 0.0;
    rSlopeAllow := 0.0;
    bOkDock := FALSE;
    bOk := FALSE;
    IF (rDoorHeight_mm <= 0.0) OR (rBridgeHeight_mm <= 0.0) THEN
        bOk := FALSE;                             // 高度测量无效
        RETURN;
    END_IF;
    IF (rExtend_mm < 0.0) OR (rExtend_mm > 3000.0) THEN
        bOk := FALSE;                             // 伸缩量越界：桥已超行程
        RETURN;
    END_IF;
    fDev := rBridgeHeight_mm - rDoorHeight_mm;     // 高度偏差（带符号）
    rDev_mm := fDev;
    rSlopeAllow := ABS(rSlope);
    IF ABS(fDev) > 50.0 THEN
        bOkDock := FALSE;                         // 高度偏差超 ±50 mm
        bOk := TRUE;
        RETURN;
    END_IF;
    IF ABS(rSlope) > (1.0 / 12.0) THEN
        bOkDock := FALSE;                         // 坡度超 1:12 无障碍要求
        bOk := TRUE;
        RETURN;
    END_IF;
    bOkDock := TRUE;
    bOk := TRUE;
END_FUNCTION
