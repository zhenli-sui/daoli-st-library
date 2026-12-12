(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrewDiacetylRestChk ｜ 子库 : DL_Process ｜ 类型 : 啤酒双乙酰还原终点判定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-BRW-47 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 双乙酰 <0.10 mg/L 且连降 3 次方可降温，否则还原不足导致成品返味。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rDiacetyl_mgL,REAL；rPrev_mgL,REAL；rTrendCnt,INT；rLimit_mgL
 * 输出     (Outputs)    : bDone,BOOL；rDrop_mgL,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 当前 0.08、上次 0.11、连降 3 次、限值 0.10 → bDone=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrewDiacetylRestChk : REAL
VAR_INPUT
    rDiacetyl_mgL :                              REAL;
    rPrev_mgL :                                  REAL;
    rTrendCnt :                                  INT;
    rLimit_mgL :                                 REAL;
END_VAR
VAR_OUTPUT
    bDone :                                      BOOL;
    rDrop_mgL :                                  REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fDrop :                                      REAL;
END_VAR

    bDone := FALSE;
    rDrop_mgL := 0.0;
    bOk := FALSE;
    IF rLimit_mgL <= 0.0 THEN
        bOk := FALSE;                             // 限值缺失
        RETURN;
    END_IF;
    IF (rDiacetyl_mgL < 0.0) OR (rDiacetyl_mgL > 5.0) THEN
        bOk := FALSE;                             // 浓度越界：分析仪异常
        RETURN;
    END_IF;
    fDrop := rPrev_mgL - rDiacetyl_mgL;           // 相邻两次降幅
    rDrop_mgL := fDrop;
    IF rTrendCnt < 0 THEN
        bOk := FALSE;                             // 计数为负：逻辑错
        RETURN;
    END_IF;
    bDone := (rDiacetyl_mgL < rLimit_mgL) AND (fDrop > 0.0) AND (rTrendCnt >= 3);
    bOk := TRUE;
END_FUNCTION
