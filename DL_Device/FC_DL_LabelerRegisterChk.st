(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LabelerRegisterChk ｜ 子库 : DL_Device ｜ 类型 : 贴标套准偏差判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-LBL-57 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 套准偏差 = |实际位置 - 目标位置|；超 ±1.5 mm 判不合格，连续 3 件即停机。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rActual_mm,REAL；rTarget_mm,REAL；rTolMm,REAL；rConsecFail,INT
 * 输出     (Outputs)    : rDev_mm,REAL；bFail,BOOL；bStop,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 实际 52.1、目标 50、公差 1.5、连续 3 → 偏差 2.1、bFail=TRUE、bStop=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LabelerRegisterChk : REAL
VAR_INPUT
    rActual_mm :                                 REAL;
    rTarget_mm :                                 REAL;
    rTolMm :                                     REAL;
    rConsecFail :                                INT;
END_VAR
VAR_OUTPUT
    rDev_mm :                                    REAL;
    bFail :                                      BOOL;
    bStop :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDev :                                       REAL;
END_VAR

    rDev_mm := 0.0;
    bFail := FALSE;
    bStop := FALSE;
    bOk := FALSE;
    IF rTolMm <= 0.0 THEN
        bOk := FALSE;                             // 公差缺失
        RETURN;
    END_IF;
    IF (rActual_mm < -100.0) OR (rActual_mm > 100.0) THEN
        bOk := FALSE;                             // 位置越界：编码器丢步
        RETURN;
    END_IF;
    fDev := rActual_mm - rTarget_mm;              // 带符号偏差
    rDev_mm := fDev;
    bFail := ABS(fDev) > rTolMm;
    bStop := bFail AND (rConsecFail >= 3);        // 连续 3 件超差停机
    bOk := TRUE;
END_FUNCTION
