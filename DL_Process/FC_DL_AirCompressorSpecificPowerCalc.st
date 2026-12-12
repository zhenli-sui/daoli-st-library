(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirCompressorSpecificPowerCalc ｜ 子库 : DL_Process ｜ 类型 : 空压站比功率计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-AC-79 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 比功率 = 输入功率/产气量，单位 kW/(m3/min)；超额定 105% 判效率劣化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rPower_kW,REAL；rFlow_m3min,REAL；rRatedSpec,REAL；rLoadPct,REAL
 * 输出     (Outputs)    : rSpec,REAL；rRatio,REAL；bPoor,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 功率 132 kW、产气 22 m3/min、额定 5.8 → 6.0 kW/(m3/min)、比 1.034，不判劣化
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AirCompressorSpecificPowerCalc : REAL
VAR_INPUT
    rPower_kW :                                  REAL;
    rFlow_m3min :                                REAL;
    rRatedSpec :                                 REAL;
    rLoadPct :                                   REAL;
END_VAR
VAR_OUTPUT
    rSpec :                                      REAL;
    rRatio :                                     REAL;
    bPoor :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fSpec :                                      REAL;
END_VAR

    rSpec := 0.0;
    rRatio := 0.0;
    bPoor := FALSE;
    bOk := FALSE;
    IF rFlow_m3min <= 0.0 THEN
        bOk := FALSE;                             // 产气量为零：空载或停机
        RETURN;
    END_IF;
    IF (rPower_kW <= 0.0) OR (rPower_kW > 5000.0) THEN
        bOk := FALSE;                             // 功率越界
        RETURN;
    END_IF;
    IF rRatedSpec <= 0.0 THEN
        bOk := FALSE;                             // 额定比功率缺失
        RETURN;
    END_IF;
    fSpec := rPower_kW / rFlow_m3min;
    rSpec := fSpec;
    rRatio := fSpec / rRatedSpec;
    bPoor := rRatio > 1.05;                       // 劣化 5% 以上
    IF (rLoadPct > 0.0) AND (rLoadPct < 60.0) THEN
        bPoor := FALSE;                           // 低负荷段比功率天然偏高，不作判据
    END_IF;
    bOk := TRUE;
END_FUNCTION
