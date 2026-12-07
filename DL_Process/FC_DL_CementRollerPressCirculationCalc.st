(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementRollerPressCirculationCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   辊压机终粉磨（或联合粉磨）循环负荷、比功耗与成品率：
 *      循环负荷 K=回料/新料；通过量 P=新料+回料；比功耗=装机功率/通过量；成品率=成品量/通过量。
 *      K 过小（<0.8）说明辊压偏松、挤压次数不足，颗粒裂纹少、磨机产量上不去；
 *      K 过大（>2.5）说明分级效率差、大量成品被反复循环，电耗反升。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 喂料/回料/成品 t/h，功率 kW；输出 K（无量纲）、比功耗 kWh/t、成品率 %
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFreshTph        : REAL                       ｜ 新喂料 t/h
// [IN  ] fRecircTph       : REAL                       ｜ 回料 t/h
// [IN  ] fFinesTph        : REAL                       ｜ 成品（合格细粉）t/h
// [IN  ] fPowerKw         : REAL                       ｜ 辊压机功率 kW
// [OUT ] fCircRatio       : REAL                       ｜ 循环负荷比 K
// [OUT ] fThroughputTph   : REAL                       ｜ 通过量 t/h
// [OUT ] fSpecPowerKwhT   : REAL                       ｜ 比功耗 kWh/t
// [OUT ] fYieldPct        : REAL                       ｜ 成品率 %
// [OUT ] bUnderPressed    : BOOL                       ｜ 挤压不足（K<0.8）
// [OUT ] bOverCirc        : BOOL                       ｜ 循环失控（K>2.5）
// 计算口径 / formula: K=Recirc/Fresh；P=Fresh+Recirc；e=kW/P；y=Fines/P；K<0.8 挤压不足，K>2.5 循环失控
// 调用示例 / usage:
//   bOk := FC_DL_CementRollerPressCirculationCalc(fFreshTph := 120.0, fRecircTph := 180.0,
//           fFinesTph := 155.0, fPowerKw := 1500.0, fCircRatio => fK,
//           fThroughputTph => fP, fSpecPowerKwhT => fE, fYieldPct => fY);
//   // 期望输出: fK=1.50 fP=300.0 fE=5.000 fY=51.67
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementRollerPressCirculationCalc : BOOL
VAR_INPUT
    fFreshTph        : REAL                      ;  // 新喂料 t/h / Fresh feed rate
    fRecircTph       : REAL                      ;  // 回料 t/h / Circulating load rate
    fFinesTph        : REAL                      ;  // 成品（合格细粉）t/h / Finished fines rate
    fPowerKw         : REAL                      ;  // 辊压机功率 kW / Roller press power
END_VAR
VAR_OUTPUT
    fCircRatio       : REAL                      ;  // 循环负荷比 K / Circulation ratio
    fThroughputTph   : REAL                      ;  // 通过量 t/h / Pass throughput
    fSpecPowerKwhT   : REAL                      ;  // 比功耗 kWh/t / Specific power
    fYieldPct        : REAL                      ;  // 成品率 % / Fines yield
    bUnderPressed    : BOOL                      ;  // 挤压不足（K<0.8） / Under-pressed
    bOverCirc        : BOOL                      ;  // 循环失控（K>2.5） / Excess circulation
END_VAR

IF fFreshTph <= 0.0 THEN
    fCircRatio := 0.0; fThroughputTph := 0.0; fSpecPowerKwhT := 0.0; fYieldPct := 0.0;
    bUnderPressed := FALSE; bOverCirc := FALSE;
    FC_DL_CementRollerPressCirculationCalc := FALSE;
    RETURN;
END_IF;

fThroughputTph := fFreshTph + fRecircTph;
IF fThroughputTph <= 0.0 THEN
    FC_DL_CementRollerPressCirculationCalc := FALSE;
    RETURN;
END_IF;

fCircRatio := fRecircTph / fFreshTph;
fSpecPowerKwhT := fPowerKw / fThroughputTph;
fYieldPct := fFinesTph / fThroughputTph * 100.0;

bUnderPressed := fCircRatio < 0.8;
bOverCirc      := fCircRatio > 2.5;

FC_DL_CementRollerPressCirculationCalc := (bUnderPressed = FALSE) AND (bOverCirc = FALSE);

END_FUNCTION
