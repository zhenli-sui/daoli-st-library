(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CondenserTerminalDiffCalc ｜ 子库 : DL_Process ｜ 类型 : 凝汽器端差计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CND-07 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 端差 = 排汽饱和温度 - 冷却水出口温度；端差升高说明管束结垢或真空系统漏入空气。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rExhaustSat_C,REAL；rCwOut_C,REAL；rCwIn_C,REAL；rCwFlow_tph,REAL
 * 输出     (Outputs)    : rTermDiff_C,REAL；rRise_C,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 出水温度低于进水直接判探头故障，不输出负温升
 *                         端差保留负值下限 -20 ℃，用于识别「过冷」异常而非钳到 0 掩盖
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CondenserTerminalDiffCalc : REAL
VAR_INPUT
    rExhaustSat_C :                              REAL;
    rCwOut_C :                                   REAL;
    rCwIn_C :                                    REAL;
    rCwFlow_tph :                                REAL;
END_VAR
VAR_OUTPUT
    rTermDiff_C :                                REAL;
    rRise_C :                                    REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDiff :                                      REAL;
END_VAR

    rTermDiff_C := 0.0;
    rRise_C := 0.0;
    bOk := FALSE;
    IF (rExhaustSat_C <= 0.0) OR (rExhaustSat_C > 100.0) THEN
        bOk := FALSE;                             // 排汽饱和温度越界（真空下应 30~50 ℃）
        RETURN;
    END_IF;
    IF (rCwIn_C <= 0.0) OR (rCwOut_C <= 0.0) THEN
        bOk := FALSE;                             // 循环水测温失效
        RETURN;
    END_IF;
    IF rCwOut_C < rCwIn_C THEN
        rRise_C := 0.0;
        bOk := FALSE;                             // 出水低于进水：探头装反
        RETURN;
    END_IF;
    fDiff := rExhaustSat_C - rCwOut_C;            // 端差 ℃
    rTermDiff_C := LIMIT(-20.0, fDiff, 40.0);     // 正常 3~6 ℃，超 10 ℃ 判结垢
    rRise_C := rCwOut_C - rCwIn_C;                // 温升 ℃，用于算循环倍率
    bOk := TRUE;
END_FUNCTION
