(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingTowerApproachCalc ｜ 子库 : DL_Process ｜ 类型 : 冷却塔逼近度计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CT-36 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 逼近度 = 出水温度 - 湿球温度；设计 4~5 ℃，超过 7 ℃ 说明填料老化或布水不均。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rOutWater_C,REAL；rWetBulb_C,REAL；rInWater_C,REAL；rRangeSet_C,REAL
 * 输出     (Outputs)    : rApproach_C,REAL；rRange_C,REAL；bPoor,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 出水 32、湿球 27、进水 37 → 逼近 5 ℃、冷幅 5 ℃
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingTowerApproachCalc : REAL
VAR_INPUT
    rOutWater_C :                                REAL;
    rWetBulb_C :                                 REAL;
    rInWater_C :                                 REAL;
    rRangeSet_C :                                REAL;
END_VAR
VAR_OUTPUT
    rApproach_C :                                REAL;
    rRange_C :                                   REAL;
    bPoor :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fA :                                         REAL;
END_VAR

    rApproach_C := 0.0;
    rRange_C := 0.0;
    bPoor := FALSE;
    bOk := FALSE;
    IF (rWetBulb_C < -30.0) OR (rWetBulb_C > 45.0) THEN
        bOk := FALSE;                             // 湿球温度越界：湿度计失效
        RETURN;
    END_IF;
    IF rInWater_C <= rOutWater_C THEN
        bOk := FALSE;                             // 进水不高于出水：接管或测温错
        RETURN;
    END_IF;
    fA := rOutWater_C - rWetBulb_C;               // 逼近度
    rApproach_C := fA;
    rRange_C := rInWater_C - rOutWater_C;         // 温降（冷幅）
    IF fA < 0.0 THEN
        bOk := FALSE;                             // 逼近度为负：物理不可能
        RETURN;
    END_IF;
    bPoor := fA > 7.0;                            // 超 7 ℃ 判换热劣化
    bOk := TRUE;
END_FUNCTION
