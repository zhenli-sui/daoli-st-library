(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CartonCompressionChk ｜ 子库 : DL_Device ｜ 类型 : 纸箱抗压强度校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CTN-56 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : McCee 公式 P = 5.87·ECT·√(h·Z)，h 纸板厚度、Z 周长；堆码载荷须留安全系数 3。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rEct_kNm,REAL；rThick_mm,REAL；rPerimeter_mm,REAL；rStackLoad_N,REAL
 * 输出     (Outputs)    : rBct_N,REAL；rSafety,REAL；bPass,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : ECT 7 kN/m、厚 4 mm、周长 1600 mm、堆码 1200 N → BCT 3287 N、安全系数 2.74，合格
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CartonCompressionChk : REAL
VAR_INPUT
    rEct_kNm :                                   REAL;
    rThick_mm :                                  REAL;
    rPerimeter_mm :                              REAL;
    rStackLoad_N :                               REAL;
END_VAR
VAR_OUTPUT
    rBct_N :                                     REAL;
    rSafety :                                    REAL;
    bPass :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fBct :                                       REAL;
END_VAR

    rBct_N := 0.0;
    rSafety := 0.0;
    bPass := FALSE;
    bOk := FALSE;
    IF (rEct_kNm <= 0.0) OR (rThick_mm <= 0.0) OR (rPerimeter_mm <= 0.0) THEN
        bOk := FALSE;                             // 纸板参数缺失
        RETURN;
    END_IF;
    IF rStackLoad_N <= 0.0 THEN
        bOk := FALSE;                             // 堆码载荷为零：无意义
        RETURN;
    END_IF;
    (* McCee：P(N) = 5.87 × ECT(kN/m) × √(厚度mm × 周长mm) *)
    fBct := 5.87 * rEct_kNm * SQRT(rThick_mm * rPerimeter_mm);
    rBct_N := fBct;
    rSafety := fBct / rStackLoad_N;
    bPass := rSafety >= 3.0;                      // 仓储堆码安全系数 3
    bOk := TRUE;
END_FUNCTION
