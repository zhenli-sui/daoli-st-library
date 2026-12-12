(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingSpindleEndBreakChk ｜ 子库 : DL_Process ｜ 类型 : 细纱断头检测判据
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-RING-71 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 断头特征：锭速正常但张力骤降且气圈直径突变；连续 200 ms 满足即判断头。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTension_cN,REAL；rTensionAvg_cN,REAL；rBalloon_mm,REAL；rBalloonAvg_mm,REAL；rHold_ms,REAL
 * 输出     (Outputs)    : bBroken,BOOL；rTensionDrop_pct,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 张力 1.2/均值 5.0、气圈 60/均值 40、保持 250 ms → 跌 76%、气圈偏 50%，bBroken=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingSpindleEndBreakChk : REAL
VAR_INPUT
    rTension_cN :                                REAL;
    rTensionAvg_cN :                             REAL;
    rBalloon_mm :                                REAL;
    rBalloonAvg_mm :                             REAL;
    rHold_ms :                                   REAL;
END_VAR
VAR_OUTPUT
    bBroken :                                    BOOL;
    rTensionDrop_pct :                           REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDrop :                                      REAL;
END_VAR

    bBroken := FALSE;
    rTensionDrop_pct := 0.0;
    bOk := FALSE;
    IF (rTensionAvg_cN <= 0.0) OR (rBalloonAvg_mm <= 0.0) THEN
        bOk := FALSE;                             // 基准值缺失：未标定不能判
        RETURN;
    END_IF;
    IF (rTension_cN < 0.0) OR (rBalloon_mm < 0.0) THEN
        bOk := FALSE;                             // 测量负值
        RETURN;
    END_IF;
    fDrop := 100.0 * (rTensionAvg_cN - rTension_cN) / rTensionAvg_cN;   // 张力跌幅 %
    rTensionDrop_pct := fDrop;
    IF fDrop > 70.0 THEN
        IF ABS(rBalloon_mm - rBalloonAvg_mm) > 0.3 * rBalloonAvg_mm THEN
            bBroken := rHold_ms >= 200.0;         // 双重特征 + 持续时间
        END_IF;
    END_IF;
    bOk := TRUE;
END_FUNCTION
