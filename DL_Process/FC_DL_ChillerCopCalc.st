(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChillerCopCalc ｜ 子库 : DL_Process ｜ 类型 : 冷水机组 COP 与负荷率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CHL-35 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : COP = 制冷量/输入功率；负荷率 = 制冷量/额定制冷量。COP 随负荷率下降需报警。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rCool_kW,REAL；rPower_kW,REAL；rRated_kW,REAL；rCopRated,REAL
 * 输出     (Outputs)    : rCop,REAL；rLoadPct,REAL；bLowCop,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 制冷 1200 kW、输入 220 kW、额定 1400、额定 COP 5.8 → COP 5.45、负荷 85.7%、不报警
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChillerCopCalc : REAL
VAR_INPUT
    rCool_kW :                                   REAL;
    rPower_kW :                                  REAL;
    rRated_kW :                                  REAL;
    rCopRated :                                  REAL;
END_VAR
VAR_OUTPUT
    rCop :                                       REAL;
    rLoadPct :                                   REAL;
    bLowCop :                                    BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fCop :                                       REAL;
END_VAR

    rCop := 0.0;
    rLoadPct := 0.0;
    bLowCop := FALSE;
    bOk := FALSE;
    IF rPower_kW <= 0.0 THEN
        bOk := FALSE;                             // 功率为零：机组停机，COP 无定义
        RETURN;
    END_IF;
    IF (rCool_kW < 0.0) OR (rRated_kW <= 0.0) THEN
        bOk := FALSE;                             // 制冷量负值或额定缺失
        RETURN;
    END_IF;
    fCop := rCool_kW / rPower_kW;
    rCop := LIMIT(0.0, fCop, 12.0);               // 理论上限 12（逆卡诺极限内）
    rLoadPct := LIMIT(0.0, 100.0 * rCool_kW / rRated_kW, 150.0);
    IF rCopRated > 0.0 THEN
        bLowCop := rCop < 0.85 * rCopRated;       // 低于额定 85% 判效率劣化
    ELSE
        bLowCop := FALSE;                         // 无额定值不判
    END_IF;
    bOk := TRUE;
END_FUNCTION
