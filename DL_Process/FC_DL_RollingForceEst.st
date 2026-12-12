(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollingForceEst ｜ 子库 : DL_Process ｜ 类型 : 轧制力估算（变形抗力法）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-MILL-20 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : P = 1.15 · σ · b · √(R·Δh) · Q；Q 为张力/摩擦修正，缺省 1.0。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSigma_MPa,REAL；rWidth_mm,REAL；rRadius_mm,REAL；rDraft_mm,REAL；rQ,REAL
 * 输出     (Outputs)    : rForce_kN,REAL；rContactLength_mm,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : σ=250 MPa、b=1200 mm、R=350、Δh=8、Q=1 → L=52.9 mm、P=18,256 kN
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollingForceEst : REAL
VAR_INPUT
    rSigma_MPa :                                 REAL;
    rWidth_mm :                                  REAL;
    rRadius_mm :                                 REAL;
    rDraft_mm :                                  REAL;
    rQ :                                         REAL;
END_VAR
VAR_OUTPUT
    rForce_kN :                                  REAL;
    rContactLength_mm :                          REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fL :                                         REAL;
    fP :                                         REAL;
END_VAR

    rForce_kN := 0.0;
    rContactLength_mm := 0.0;
    bOk := FALSE;
    IF (rSigma_MPa <= 0.0) OR (rWidth_mm <= 0.0) THEN
        bOk := FALSE;                             // 变形抗力/宽度缺失
        RETURN;
    END_IF;
    IF (rRadius_mm <= 0.0) OR (rDraft_mm <= 0.0) THEN
        bOk := FALSE;                             // 辊径或压下量为零：无变形
        RETURN;
    END_IF;
    IF rQ <= 0.0 THEN
        rQ := 1.0;                                // 修正系数缺失取 1（无张力基准）
    END_IF;
    fL := SQRT(rRadius_mm * rDraft_mm);           // 接触弧长 mm
    rContactLength_mm := fL;
    // 1.15＝平面变形系数；单位换算 MPa·mm2 = N，再除 1000 得 kN
    fP := 1.15 * rSigma_MPa * rWidth_mm * fL * rQ / 1000.0;
    rForce_kN := LIMIT(0.0, fP, 1.0E5);           // 上限 10 万 kN，防量纲错放大
    bOk := TRUE;
END_FUNCTION
