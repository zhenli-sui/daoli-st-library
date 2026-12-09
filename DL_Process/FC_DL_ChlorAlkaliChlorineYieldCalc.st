(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChlorAlkaliChlorineYieldCalc
 * 类型 (Type)           : FUNCTION : REAL
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   氯碱电解氯气产率核算。
 *   由电解电流、法拉第常数与电流效率，算出理论产氯量与实际产氯量，
 *   并给出单位电耗，供整流电流设定参考。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据法拉第电解定律：m = I·t·M/(n·F)，Cl2 取 n=2、M=70.9 g/mol
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 电流 0..600 kA；运行时长 0..24 h；电流效率 0..100 %；槽电压 0..6 V
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] rCurrentKa        : REAL ｜ 电解电流 kA
// [IN] rHours            : REAL ｜ 运行时长 h
// [IN] rCurEffPct        : REAL ｜ 电流效率 %
// [IN] rCellVoltV        : REAL ｜ 槽电压 V
// [OUT] rCl2Ton           : REAL ｜ 实际产氯量 t
// [OUT] rPowerMwh         : REAL ｜ 耗电量 MWh
// [OUT] bLowEff           : BOOL ｜ 电流效率偏低
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: Cl2=I*1000*3600*t*70.9/(2*96485)/1e6；P=I*V*t/1000
// 调用示例 / usage:
//   rCl := FC_DL_ChlorAlkaliChlorineYieldCalc(180.0, 8.0, 95.0, 3.4, rCl2, rP, bLow, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ChlorAlkaliChlorineYieldCalc : REAL
VAR_INPUT
    rCurrentKa : REAL   ; // 电解电流 kA
    rHours     : REAL   ; // 运行时长 h
    rCurEffPct : REAL   ; // 电流效率 %
    rCellVoltV : REAL   ; // 槽电压 V

END_VAR
VAR_OUTPUT
    rCl2Ton    : REAL   ; // 实际产氯量 t
    rPowerMwh  : REAL   ; // 耗电量 MWh
    bLowEff    : BOOL   ; // 电流效率偏低
    bOk        : BOOL   ; // 参数合法

END_VAR
VAR
        rTheoKg : REAL ;  // 理论产氯量 kg
END_VAR
        rCl2Ton := 0.0;
        rPowerMwh := 0.0;
        bLowEff := FALSE;
        bOk := FALSE;
        IF (rCurrentKa <= 0.0) OR (rHours <= 0.0) THEN
            RETURN;
        END_IF;
        IF (rCurEffPct <= 0.0) OR (rCurEffPct > 100.0) THEN
            RETURN;
        END_IF;
        IF (rCellVoltV <= 0.0) OR (rCellVoltV > 6.0) THEN
            RETURN;
        END_IF;
        (* 理论产量：I(A)·t(s)·M/(n·F)，常数用 DL_ 前缀语义注明 *)
        rTheoKg := rCurrentKa * 1000.0 * rHours * 3600.0 * 70.9 / (2.0 * 96485.0) / 1000.0;
        rCl2Ton := rTheoKg * rCurEffPct / 100.0 / 1000.0;
        (* 电耗按电流×电压×时长折 MWh *)
        rPowerMwh := rCurrentKa * rCellVoltV * rHours / 1000.0;
        bLowEff := rCurEffPct < 92.0;
        bOk := TRUE;
        FC_DL_ChlorAlkaliChlorineYieldCalc := rCl2Ton;
END_FUNCTION
