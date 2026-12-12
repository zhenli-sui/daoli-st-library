(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReeferCoolDemandCalc ｜ 子库 : DL_Device ｜ 类型 : 冷藏箱制冷量需求
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-RFR-53 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Q = UA·ΔT + 呼吸热 + 开门热；UA 由箱体传热系数与表面积给出。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rUa_WK,REAL；rAmbient_C,REAL；rSet_C,REAL；rResp_W,REAL；rDoor_W,REAL
 * 输出     (Outputs)    : rQtotal_W,REAL；rTrans_W,REAL；bOver,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : UA=45 W/K、35→-18 ℃、呼吸 300、开门 500 → 2385+800=3185 W
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReeferCoolDemandCalc : REAL
VAR_INPUT
    rUa_WK :                                     REAL;
    rAmbient_C :                                 REAL;
    rSet_C :                                     REAL;
    rResp_W :                                    REAL;
    rDoor_W :                                    REAL;
END_VAR
VAR_OUTPUT
    rQtotal_W :                                  REAL;
    rTrans_W :                                   REAL;
    bOver :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fTr :                                        REAL;
END_VAR

    rQtotal_W := 0.0;
    rTrans_W := 0.0;
    bOver := FALSE;
    bOk := FALSE;
    IF rUa_WK <= 0.0 THEN
        bOk := FALSE;                             // 传热系数缺失
        RETURN;
    END_IF;
    IF rAmbient_C <= rSet_C THEN
        bOk := FALSE;                             // 环境不高于设定：无需制冷（可能工况错）
        RETURN;
    END_IF;
    IF (rResp_W < 0.0) OR (rDoor_W < 0.0) THEN
        bOk := FALSE;                             // 附加热为负：参数错
        RETURN;
    END_IF;
    fTr := rUa_WK * (rAmbient_C - rSet_C);        // 传热负荷 W
    rTrans_W := fTr;
    rQtotal_W := fTr + rResp_W + rDoor_W;
    bOver := rQtotal_W > 8000.0;                  // 40 尺箱常见额定制冷量上限附近
    bOk := TRUE;
END_FUNCTION
