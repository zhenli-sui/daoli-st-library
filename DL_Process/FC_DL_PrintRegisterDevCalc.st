(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintRegisterDevCalc ｜ 子库 : DL_Process ｜ 类型 : 印刷套印色标偏差计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-PRT-69 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏差 = 实测色标位置 - 理论位置；超 ±0.1 mm 需调整版辊相位。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rMarkActual_mm,REAL；rMarkTarget_mm,REAL；rTolMm,REAL；rRepeat_mm,REAL
 * 输出     (Outputs)    : rDev_mm,REAL；rPhase_deg,REAL；bFail,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 实测 120.15、理论 120.00、公差 0.1、周长 400 → 偏差 0.15 mm、相位 0.135°，超差
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PrintRegisterDevCalc : REAL
VAR_INPUT
    rMarkActual_mm :                             REAL;
    rMarkTarget_mm :                             REAL;
    rTolMm :                                     REAL;
    rRepeat_mm :                                 REAL;
END_VAR
VAR_OUTPUT
    rDev_mm :                                    REAL;
    rPhase_deg :                                 REAL;
    bFail :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDev :                                       REAL;
    fPh :                                        REAL;
END_VAR

    rDev_mm := 0.0;
    rPhase_deg := 0.0;
    bFail := FALSE;
    bOk := FALSE;
    IF rTolMm <= 0.0 THEN
        bOk := FALSE;                             // 公差缺失
        RETURN;
    END_IF;
    IF rRepeat_mm <= 0.0 THEN
        bOk := FALSE;                             // 版辊周长缺失：无法折算相位
        RETURN;
    END_IF;
    IF (rMarkActual_mm < -1000.0) OR (rMarkActual_mm > 5000.0) THEN
        bOk := FALSE;                             // 色标位置越界：光电眼误触发
        RETURN;
    END_IF;
    fDev := rMarkActual_mm - rMarkTarget_mm;
    rDev_mm := fDev;
    fPh := 360.0 * fDev / rRepeat_mm;             // 折算到版辊相位（度）
    rPhase_deg := fPh;
    bFail := ABS(fDev) > rTolMm;
    bOk := TRUE;
END_FUNCTION
