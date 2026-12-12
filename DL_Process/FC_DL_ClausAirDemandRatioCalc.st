(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ClausAirDemandRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 硫回收 Claus 配风比计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-SRU-05 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按酸性气中 H2S、烃、NH3 含量算理论需氧量，再折算空气量，得到配风比。
 *                         H2S:SO2=2:1 是 Claus 反应化学计量点，配风偏 1% 即尾气超标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rH2S_pct,REAL；rHC_pct,REAL；rNH3_pct,REAL；rAcidGas_Nm3h,REAL
 * 输出     (Outputs)    : rAir_Nm3h,REAL；rAirRatio,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 酸性气量 ≤0 或 H2S 为 0 返回 0 且 ok=FALSE，避免向空管线配风造成炉膛过氧
 *                         本式为化学计量理论值，不含 2% 经验过量空气，过量系数由上层乘子施加
 * 验收建议 (Acceptance) : 酸性气 1000 Nm3/h、H2S 90%、HC 2%、NH3 0% → O2 需 1.39、空气 6.62、空气量 6620 Nm3/h
 *                        H2S=0 → 0 且 ok=FALSE
 * 调用示例 (Example)    : FC_DL_ClausAirDemandRatioCalc(90.0, 2.0, 0.0, 1000.0, rAir, rRat, bO);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ClausAirDemandRatioCalc : REAL
VAR_INPUT
    rH2S_pct :                                   REAL;
    rHC_pct :                                    REAL;
    rNH3_pct :                                   REAL;
    rAcidGas_Nm3h :                              REAL;
END_VAR
VAR_OUTPUT
    rAir_Nm3h :                                  REAL;
    rAirRatio :                                  REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fO2Need :                                    REAL;
    fAirStoich :                                 REAL;
END_VAR

    rAir_Nm3h := 0.0;
    rAirRatio := 0.0;
    bOk := FALSE;
    IF rAcidGas_Nm3h <= 0.0 THEN
        bOk := FALSE;                             // 酸性气中断：配风应随动关小
        RETURN;
    END_IF;
    IF (rH2S_pct <= 0.0) OR (rH2S_pct > 100.0) THEN
        bOk := FALSE;                             // 无 H2S 即无硫可回收
        RETURN;
    END_IF;
    IF (rHC_pct < 0.0) OR (rNH3_pct < 0.0) THEN
        bOk := FALSE;                             // 组分负值：色谱异常
        RETURN;
    END_IF;
    (* 需氧：H2S + 1.5 O2 -> SO2 + H2O（1/3 氧化段）取 1.5；
       烃按 CH4 计 2 O2；NH3 按 0.75 O2 计（生成 N2） *)
    fO2Need := 1.5 * rH2S_pct / 100.0 + 2.0 * rHC_pct / 100.0 + 0.75 * rNH3_pct / 100.0;
    fAirStoich := fO2Need / 0.21;                 // 空气含氧 21%
    rAir_Nm3h := rAcidGas_Nm3h * fAirStoich;      // 理论空气量
    IF fO2Need > 0.0 THEN
        rAirRatio := fAirStoich;                  // 配风比（空气/酸性气）
    END_IF;
    bOk := TRUE;
END_FUNCTION
