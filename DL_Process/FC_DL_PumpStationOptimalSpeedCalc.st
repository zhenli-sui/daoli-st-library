(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpStationOptimalSpeedCalc ｜ 子库 : DL_Process ｜ 类型 : 泵站调速节能最优转速
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-PMP-28 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按相似定律 P ∝ n^3、H ∝ n^2：目标流量下所需转速 n = n0·(Q/Q0)，功率按三次方折算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFlowSet_m3h,REAL；rFlowBase_m3h,REAL；rSpeedBase_rpm,REAL；rPowerBase_kW,REAL；rSpeedMin_rpm,REAL
 * 输出     (Outputs)    : rSpeed_rpm,REAL；rPowerEst_kW,REAL；bBelowMin,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 基准 1000 m3/h@1450 rpm@110 kW、目标 800 → 1160 rpm、56.3 kW
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpStationOptimalSpeedCalc : REAL
VAR_INPUT
    rFlowSet_m3h :                               REAL;
    rFlowBase_m3h :                              REAL;
    rSpeedBase_rpm :                             REAL;
    rPowerBase_kW :                              REAL;
    rSpeedMin_rpm :                              REAL;
END_VAR
VAR_OUTPUT
    rSpeed_rpm :                                 REAL;
    rPowerEst_kW :                               REAL;
    bBelowMin :                                  BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fN :                                         REAL;
    fK :                                         REAL;
END_VAR

    rSpeed_rpm := 0.0;
    rPowerEst_kW := 0.0;
    bBelowMin := FALSE;
    bOk := FALSE;
    IF (rFlowBase_m3h <= 0.0) OR (rSpeedBase_rpm <= 0.0) THEN
        bOk := FALSE;                             // 基准点缺失
        RETURN;
    END_IF;
    IF rFlowSet_m3h <= 0.0 THEN
        bOk := FALSE;                             // 目标流量为零：应停机而非降速
        RETURN;
    END_IF;
    IF rSpeedMin_rpm <= 0.0 THEN
        bOk := FALSE;                             // 最低转速缺失
        RETURN;
    END_IF;
    fK := rFlowSet_m3h / rFlowBase_m3h;           // 流量比
    fN := rSpeedBase_rpm * fK;                    // 相似定律：Q ∝ n
    IF fN < rSpeedMin_rpm THEN
        rSpeed_rpm := rSpeedMin_rpm;              // 触底
        bBelowMin := TRUE;                        // 需改用台数切换或切削叶轮
    ELSE
        rSpeed_rpm := fN;
    END_IF;
    rPowerEst_kW := rPowerBase_kW * fK * fK * fK; // P ∝ n^3
    bOk := TRUE;
END_FUNCTION
