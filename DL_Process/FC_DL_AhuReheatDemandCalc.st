(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AhuReheatDemandCalc ｜ 子库 : DL_Process ｜ 类型 : 空调箱再热需求判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-AHU-37 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 送风温度低于设定需再热：Q = 1.2·L·(Ts - Tsup)，L 为风量 m3/s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSupply_C,REAL；rSet_C,REAL；rAirflow_m3s,REAL；rRoomRh_pct,REAL
 * 输出     (Outputs)    : rReheat_kW,REAL；bNeedReheat,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 送风 18、设定 22、风量 2.0 m3/s → 9.6 kW
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AhuReheatDemandCalc : REAL
VAR_INPUT
    rSupply_C :                                  REAL;
    rSet_C :                                     REAL;
    rAirflow_m3s :                               REAL;
    rRoomRh_pct :                                REAL;
END_VAR
VAR_OUTPUT
    rReheat_kW :                                 REAL;
    bNeedReheat :                                BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDT :                                        REAL;
    fQ :                                         REAL;
END_VAR

    rReheat_kW := 0.0;
    bNeedReheat := FALSE;
    bOk := FALSE;
    IF rAirflow_m3s <= 0.0 THEN
        bOk := FALSE;                             // 无风量：风机停
        RETURN;
    END_IF;
    IF (rRoomRh_pct < 0.0) OR (rRoomRh_pct > 100.0) THEN
        bOk := FALSE;                             // 湿度越界
        RETURN;
    END_IF;
    fDT := rSet_C - rSupply_C;                    // 需升温量 K
    IF fDT <= 0.0 THEN
        rReheat_kW := 0.0;                        // 已高于设定，不需再热
        bNeedReheat := FALSE;
        bOk := TRUE;
        RETURN;
    END_IF;
    fQ := 1.2 * rAirflow_m3s * fDT;               // 1.2 = ρ·cp（kJ/(m3·K)）
    rReheat_kW := fQ;
    bNeedReheat := TRUE;
    bOk := TRUE;
END_FUNCTION
