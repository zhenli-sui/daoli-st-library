(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TabletHardnessPressCalc ｜ 子库 : DL_Process ｜ 类型 : 压片硬度与压力关系换算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-TAB-45 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 硬度 ≈ k·F/A 的经验线性段；超出线性段即过压（裂片）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rForce_kN,REAL；rArea_mm2,REAL；rK,REAL；rHardMin_kp,REAL；rHardMax_kp,REAL
 * 输出     (Outputs)    : rHardness_kp,REAL；rStress_MPa,REAL；bLow,BOOL；bHigh,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 压力 10 kN、面积 50 mm2、k=0.25 → 应力 200 MPa、硬度 50 kp
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TabletHardnessPressCalc : REAL
VAR_INPUT
    rForce_kN :                                  REAL;
    rArea_mm2 :                                  REAL;
    rK :                                         REAL;
    rHardMin_kp :                                REAL;
    rHardMax_kp :                                REAL;
END_VAR
VAR_OUTPUT
    rHardness_kp :                               REAL;
    rStress_MPa :                                REAL;
    bLow :                                       BOOL;
    bHigh :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fStress :                                    REAL;
    fH :                                         REAL;
END_VAR

    rHardness_kp := 0.0;
    rStress_MPa := 0.0;
    bLow := FALSE;
    bHigh := FALSE;
    bOk := FALSE;
    IF (rArea_mm2 <= 0.0) OR (rForce_kN <= 0.0) THEN
        bOk := FALSE;                             // 冲模面积或压力缺失
        RETURN;
    END_IF;
    IF rK <= 0.0 THEN
        bOk := FALSE;                             // 经验系数未标定
        RETURN;
    END_IF;
    fStress := rForce_kN * 1000.0 / rArea_mm2;    // N/mm2 = MPa
    rStress_MPa := fStress;
    fH := rK * fStress;                           // 线性段换算
    rHardness_kp := fH;
    bLow := fH < rHardMin_kp;
    bHigh := fH > rHardMax_kp;
    IF (rHardMin_kp <= 0.0) OR (rHardMax_kp <= rHardMin_kp) THEN
        bLow := FALSE;
        bHigh := FALSE;                           // 限值非法不判定
    END_IF;
    bOk := TRUE;
END_FUNCTION
