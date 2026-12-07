(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementSncrNsrCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   SNCR 脱硝氨水（尿素）耗量与摩尔比 NSR 核算：
 *      NOx 以 NO₂ 当量计（46 g/mol）折算摩尔流量，乘 NSR 得理论 NH₃ 摩尔量，
 *      再按 17 g/mol 与氨水浓度折算成商品氨水质量流量。
 *      NSR<1 理论上不够（脱除率必达不到），1.0~1.3 为工程常用带，>1.5 氨逃逸与空预器堵塞风险陡增。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 入口/出口 NOx mg/Nm³、烟气 Nm³/h、NSR、氨水浓度 %；NOx 按 46 g/mol 计
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fNoXInMgNm3      : REAL                       ｜ 入口 NOx mg/Nm³
// [IN  ] fNoXOutMgNm3     : REAL                       ｜ 出口 NOx mg/Nm³
// [IN  ] fGasFlowNm3h     : REAL                       ｜ 烟气量 Nm³/h
// [IN  ] fNsr             : REAL                       ｜ 氨氮摩尔比 NSR
// [IN  ] fNh3ConcPct      : REAL                       ｜ 氨水浓度 %
// [OUT ] fNoXRemovedKgH   : REAL                       ｜ 脱除 NOx（NO₂当量）kg/h
// [OUT ] fNh3MolH         : REAL                       ｜ NH₃ 摩尔流量 mol/h
// [OUT ] fNh3KgH          : REAL                       ｜ 纯 NH₃ 质量 kg/h
// [OUT ] fSolutionKgH     : REAL                       ｜ 商品氨水 kg/h
// [OUT ] bNsrHigh         : BOOL                       ｜ NSR>1.5（逃逸风险）
// [OUT ] bNsrLow          : BOOL                       ｜ NSR<1.0（量不足）
// 计算口径 / formula: ΔNOx·Q/1e6=kg/h；n=kg/46·1000；mNH3=n·NSR·17/1000；m20=mNH3/(c/100)
// 调用示例 / usage:
//   bOk := FC_DL_CementSncrNsrCalc(fNoXInMgNm3 := 450.0, fNoXOutMgNm3 := 180.0,
//           fGasFlowNm3h := 200000.0, fNsr := 1.2, fNh3ConcPct := 20.0,
//           fNoXRemovedKgH => fD, fSolutionKgH => fSol, bNsrHigh => bH);
//   // 期望输出: fD=54.0 fSol=119.7 bH=False
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementSncrNsrCalc : BOOL
VAR_INPUT
    fNoXInMgNm3      : REAL                      ;  // 入口 NOx mg/Nm³ / Inlet NOx
    fNoXOutMgNm3     : REAL                      ;  // 出口 NOx mg/Nm³ / Outlet NOx
    fGasFlowNm3h     : REAL                      ;  // 烟气量 Nm³/h / Flue gas flow
    fNsr             : REAL                      ;  // 氨氮摩尔比 NSR / NSR
    fNh3ConcPct      : REAL                      ;  // 氨水浓度 % / Ammonia solution concentration
END_VAR
VAR_OUTPUT
    fNoXRemovedKgH   : REAL                      ;  // 脱除 NOx（NO₂当量）kg/h / NOx removed
    fNh3MolH         : REAL                      ;  // NH₃ 摩尔流量 mol/h / NH3 molar flow
    fNh3KgH          : REAL                      ;  // 纯 NH₃ 质量 kg/h / Pure NH3 mass
    fSolutionKgH     : REAL                      ;  // 商品氨水 kg/h / Ammonia solution mass
    bNsrHigh         : BOOL                      ;  // NSR>1.5（逃逸风险） / NSR too high
    bNsrLow          : BOOL                      ;  // NSR<1.0（量不足） / NSR too low
END_VAR

IF (fGasFlowNm3h <= 0.0) OR (fNh3ConcPct <= 0.0) OR (fNoXOutMgNm3 >= fNoXInMgNm3) THEN
    fNoXRemovedKgH := 0.0; fNh3MolH := 0.0; fNh3KgH := 0.0; fSolutionKgH := 0.0;
    bNsrHigh := FALSE; bNsrLow := FALSE;
    FC_DL_CementSncrNsrCalc := FALSE;
    RETURN;
END_IF;

fNoXRemovedKgH := (fNoXInMgNm3 - fNoXOutMgNm3) * fGasFlowNm3h / 1000000.0;
fNh3MolH       := fNoXRemovedKgH * 1000.0 / 46.0 * fNsr;
fNh3KgH        := fNh3MolH * 17.0 / 1000.0;
fSolutionKgH   := fNh3KgH / (fNh3ConcPct / 100.0);

bNsrHigh := fNsr > 1.5;
bNsrLow  := fNsr < 1.0;

FC_DL_CementSncrNsrCalc := (bNsrHigh = FALSE) AND (bNsrLow = FALSE);

END_FUNCTION
