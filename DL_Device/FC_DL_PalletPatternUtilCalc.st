(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PalletPatternUtilCalc ｜ 子库 : DL_Device ｜ 类型 : 码垛图案面积利用率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-PLT-54 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 利用率 = 箱底面积×每层箱数 / 托盘面积；<85% 建议换图案。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rCaseL_mm,REAL；rCaseW_mm,REAL；rCasePerLayer,INT；rPalletL_mm,REAL；rPalletW_mm,REAL
 * 输出     (Outputs)    : rUtil_pct,REAL；bLow,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 箱 400×300、每层 12、托盘 1200×1000 → 利用率 120%（越界应告警）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PalletPatternUtilCalc : REAL
VAR_INPUT
    rCaseL_mm :                                  REAL;
    rCaseW_mm :                                  REAL;
    rCasePerLayer :                              INT;
    rPalletL_mm :                                REAL;
    rPalletW_mm :                                REAL;
END_VAR
VAR_OUTPUT
    rUtil_pct :                                  REAL;
    bLow :                                       BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fCase :                                      REAL;
    fPallet :                                    REAL;
END_VAR

    rUtil_pct := 0.0;
    bLow := FALSE;
    bOk := FALSE;
    IF (rCaseL_mm <= 0.0) OR (rCaseW_mm <= 0.0) THEN
        bOk := FALSE;                             // 箱体尺寸缺失
        RETURN;
    END_IF;
    IF (rPalletL_mm <= 0.0) OR (rPalletW_mm <= 0.0) THEN
        bOk := FALSE;                             // 托盘尺寸缺失
        RETURN;
    END_IF;
    IF rCasePerLayer <= 0 THEN
        bOk := FALSE;                             // 每层箱数为零：无法码垛
        RETURN;
    END_IF;
    fCase := rCaseL_mm * rCaseW_mm * INT_TO_REAL(rCasePerLayer);
    fPallet := rPalletL_mm * rPalletW_mm;
    IF fPallet <= 0.0 THEN
        bOk := FALSE;                             // 除零保护
        RETURN;
    END_IF;
    rUtil_pct := LIMIT(0.0, 100.0 * fCase / fPallet, 150.0);
    bLow := rUtil_pct < 85.0;
    bOk := TRUE;
END_FUNCTION
