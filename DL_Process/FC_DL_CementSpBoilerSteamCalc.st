(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementSpBoilerSteamCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   窑尾 SP 余热锅炉产汽量与折算功率：
 *      可回收热 Q=m·Cp·(T_in−T_out)；产汽 m_s=Q/(h_s−h_fw)/(1+排污率)。
 *      排污率必须进分母：2% 排污意味着 100 kg 汽需 102 kg 给水，
 *      忽略它会让汽量高估 2%，在 30 t/h 级别就是 600 kg/h 的账实差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 废气 kg/h、Cp kJ/(kg·K)、进出口温度 °C、汽/水焓 kJ/kg、排污率 %
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fGasKgH          : REAL                       ｜ 废气质量流量 kg/h
// [IN  ] fCpKjKgK         : REAL                       ｜ 废气比热 kJ/(kg·K)
// [IN  ] fInletTempC      : REAL                       ｜ 锅炉进口烟温 °C
// [IN  ] fOutletTempC     : REAL                       ｜ 锅炉出口烟温 °C
// [IN  ] fSteamEnthalpy   : REAL                       ｜ 蒸汽焓 kJ/kg
// [IN  ] fFeedEnthalpy    : REAL                       ｜ 给水焓 kJ/kg
// [IN  ] fBlowdownPct     : REAL                       ｜ 排污率 %
// [OUT ] fHeatKjH         : REAL                       ｜ 可回收热 kJ/h
// [OUT ] fPowerKw         : REAL                       ｜ 折算热功率 kW
// [OUT ] fSteamKgH        : REAL                       ｜ 产汽量 kg/h
// 计算口径 / formula: Q=m·Cp·ΔT；P=Q/3600；ms=Q/(hs−hfw)/(1+b/100)
// 调用示例 / usage:
//   bOk := FC_DL_CementSpBoilerSteamCalc(fGasKgH := 450000.0, fCpKjKgK := 1.05,
//           fInletTempC := 340.0, fOutletTempC := 200.0, fSteamEnthalpy := 2700.0,
//           fFeedEnthalpy := 440.0, fBlowdownPct := 2.0, fHeatKjH => fQ,
//           fPowerKw => fP, fSteamKgH => fMs);
//   // 期望输出: fQ=66150000 fP=18375.0 fMs=28696
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementSpBoilerSteamCalc : BOOL
VAR_INPUT
    fGasKgH          : REAL                      ;  // 废气质量流量 kg/h / Exhaust gas mass flow
    fCpKjKgK         : REAL                      ;  // 废气比热 kJ/(kg·K) / Gas specific heat
    fInletTempC      : REAL                      ;  // 锅炉进口烟温 °C / Inlet gas temperature
    fOutletTempC     : REAL                      ;  // 锅炉出口烟温 °C / Outlet gas temperature
    fSteamEnthalpy   : REAL                      ;  // 蒸汽焓 kJ/kg / Steam enthalpy
    fFeedEnthalpy    : REAL                      ;  // 给水焓 kJ/kg / Feedwater enthalpy
    fBlowdownPct     : REAL                      ;  // 排污率 % / Blowdown ratio
END_VAR
VAR_OUTPUT
    fHeatKjH         : REAL                      ;  // 可回收热 kJ/h / Recoverable heat
    fPowerKw         : REAL                      ;  // 折算热功率 kW / Equivalent thermal power
    fSteamKgH        : REAL                      ;  // 产汽量 kg/h / Steam output
END_VAR

IF (fGasKgH <= 0.0) OR (fCpKjKgK <= 0.0) OR (fInletTempC <= fOutletTempC) THEN
    fHeatKjH := 0.0; fPowerKw := 0.0; fSteamKgH := 0.0;
    FC_DL_CementSpBoilerSteamCalc := FALSE;
    RETURN;
END_IF;

IF (fSteamEnthalpy - fFeedEnthalpy) <= 0.0 THEN
    fHeatKjH := 0.0; fPowerKw := 0.0; fSteamKgH := 0.0;
    FC_DL_CementSpBoilerSteamCalc := FALSE;
    RETURN;
END_IF;

fHeatKjH  := fGasKgH * fCpKjKgK * (fInletTempC - fOutletTempC);
fPowerKw  := fHeatKjH / 3600.0;
fSteamKgH := fHeatKjH / (fSteamEnthalpy - fFeedEnthalpy) / (1.0 + fBlowdownPct / 100.0);

FC_DL_CementSpBoilerSteamCalc := fSteamKgH > 0.0;

END_FUNCTION
