(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementBulkLoaderFillCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   水泥散装装车装载率、剩余装车时间与库内可装车数：
 *      装载率按额定载重计（不是罐容），剩余时间 =(额载−已装)/装车速率。
 *      库内可装车数必须用"可用量/平均实装量"，用额载算会系统性高估车数（超装不允许，欠装才是常态）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 额载 t、已装 t、装车速率 t/h、库位 %、库容 t
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTruckCapT       : REAL                       ｜ 车辆额定载重 t
// [IN  ] fLoadedT         : REAL                       ｜ 已装量 t
// [IN  ] fLoadRateTph     : REAL                       ｜ 装车速率 t/h
// [IN  ] fSiloLevelPct    : REAL                       ｜ 库位 %
// [IN  ] fSiloCapT        : REAL                       ｜ 库容 t
// [OUT ] fFillPct         : REAL                       ｜ 装载率 %
// [OUT ] fRemainMin       : REAL                       ｜ 剩余装车时间 min
// [OUT ] fTrucksAvail     : REAL                       ｜ 库内可装车数
// [OUT ] bOverload        : BOOL                       ｜ 超装（>100%）
// [OUT ] bCanFinish       : BOOL                       ｜ 可一车装满
// 计算口径 / formula: η=Q/Qcap；t_rem=(Qcap−Q)/v；N=Qavail/Q（Qavail=Qcap_silo·lvl/100）
// 调用示例 / usage:
//   bOk := FC_DL_CementBulkLoaderFillCalc(fTruckCapT := 35.0, fLoadedT := 21.5,
//           fLoadRateTph := 90.0, fSiloLevelPct := 62.0, fSiloCapT := 800.0,
//           fFillPct => fEta, fRemainMin => fTm, fTrucksAvail => fN);
//   // 期望输出: fEta=61.4 fTm=9.0 fN=23.1
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementBulkLoaderFillCalc : BOOL
VAR_INPUT
    fTruckCapT       : REAL                      ;  // 车辆额定载重 t / Truck rated capacity
    fLoadedT         : REAL                      ;  // 已装量 t / Loaded mass
    fLoadRateTph     : REAL                      ;  // 装车速率 t/h / Loading rate
    fSiloLevelPct    : REAL                      ;  // 库位 % / Silo level
    fSiloCapT        : REAL                      ;  // 库容 t / Silo capacity
END_VAR
VAR_OUTPUT
    fFillPct         : REAL                      ;  // 装载率 % / Fill ratio
    fRemainMin       : REAL                      ;  // 剩余装车时间 min / Remaining loading time
    fTrucksAvail     : REAL                      ;  // 库内可装车数 / Trucks available
    bOverload        : BOOL                      ;  // 超装（>100%） / Overloaded
    bCanFinish       : BOOL                      ;  // 可一车装满 / Can complete one truck
END_VAR

IF (fTruckCapT <= 0.0) OR (fLoadRateTph <= 0.0) THEN
    fFillPct := 0.0; fRemainMin := 0.0; fTrucksAvail := 0.0;
    bOverload := FALSE; bCanFinish := FALSE;
    FC_DL_CementBulkLoaderFillCalc := FALSE;
    RETURN;
END_IF;

fFillPct  := fLoadedT / fTruckCapT * 100.0;
fRemainMin := (fTruckCapT - fLoadedT) / fLoadRateTph * 60.0;
IF fRemainMin < 0.0 THEN fRemainMin := 0.0; END_IF;

IF fLoadedT > 0.0 THEN
    fTrucksAvail := (fSiloCapT * fSiloLevelPct / 100.0) / fLoadedT;
ELSE
    fTrucksAvail := 0.0;
END_IF;

bOverload  := fFillPct > 100.0;
bCanFinish := fTrucksAvail >= 1.0;

FC_DL_CementBulkLoaderFillCalc := (bOverload = FALSE) AND bCanFinish;

END_FUNCTION
