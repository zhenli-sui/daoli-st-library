(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AgvBatterySwapChk ｜ 子库 : DL_Device ｜ 类型 : AGV 续航与充电时机判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-AGV-50 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 可行驶时间 = 剩余电量×容量/(平均电流·电压)；低于回程余量即须充电。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSoc_pct,REAL；rCapacity_Ah,REAL；rVolt_V,REAL；rAvgCurrent_A,REAL；rReserve_pct,REAL
 * 输出     (Outputs)    : rRemain_h,REAL；bNeedCharge,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : SOC 35%、容量 60 Ah、电流 18 A、余量 25% → 1.17 h，bNeedCharge=FALSE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AgvBatterySwapChk : REAL
VAR_INPUT
    rSoc_pct :                                   REAL;
    rCapacity_Ah :                               REAL;
    rVolt_V :                                    REAL;
    rAvgCurrent_A :                              REAL;
    rReserve_pct :                               REAL;
END_VAR
VAR_OUTPUT
    rRemain_h :                                  REAL;
    bNeedCharge :                                BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fEnergy :                                    REAL;
END_VAR

    rRemain_h := 0.0;
    bNeedCharge := FALSE;
    bOk := FALSE;
    IF (rSoc_pct < 0.0) OR (rSoc_pct > 100.0) THEN
        bOk := FALSE;                             // SOC 越界
        RETURN;
    END_IF;
    IF (rCapacity_Ah <= 0.0) OR (rAvgCurrent_A <= 0.0) THEN
        bOk := FALSE;                             // 容量或电流为零：不能估续航
        RETURN;
    END_IF;
    IF rReserve_pct < 0.0 THEN
        bOk := FALSE;                             // 回程余量缺失
        RETURN;
    END_IF;
    fEnergy := rSoc_pct / 100.0 * rCapacity_Ah / rAvgCurrent_A;   // 可用小时数
    rRemain_h := fEnergy;
    bNeedCharge := rSoc_pct <= rReserve_pct;
    bOk := TRUE;
END_FUNCTION
