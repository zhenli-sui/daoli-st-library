(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementClinkerSiloBlendCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   熟料库倒库均化：两库按目标 C3S（或 LSF）配比与可支撑运行时长：
 *      配比 x_A=(C_B−Target)/(C_B−C_A) 是两元线性配比的唯一解；解出配比不等于能执行，
 *      还必须核算"先用完哪个库"——可支撑小时数取 min(存量A/流量A, 存量B/流量B)，
 *      这是返料/停机风险的真正判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 两库存量 t、C3S %、目标 C3S %、总喂料 t/h；输出配比、合成值、可运行小时
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSiloAT          : REAL                       ｜ A 库存量 t
// [IN  ] fSiloAC3s        : REAL                       ｜ A 库 C3S %
// [IN  ] fSiloBT          : REAL                       ｜ B 库存量 t
// [IN  ] fSiloBC3s        : REAL                       ｜ B 库 C3S %
// [IN  ] fTargetC3s       : REAL                       ｜ 目标 C3S %
// [IN  ] fDemandTph       : REAL                       ｜ 总喂料 t/h
// [OUT ] fRatioA          : REAL                       ｜ A 库配比 0~1
// [OUT ] fBlendC3s        : REAL                       ｜ 合成 C3S %
// [OUT ] fRunHours        : REAL                       ｜ 可支撑运行小时 h
// [OUT ] bFeasible        : BOOL                       ｜ 配比可解且物料够用
// [OUT ] iBlendClass      : INT                        ｜ 1 仅A 2 混合 3 仅B
// [LOC ] nHoursB          : REAL                       ｜ B 库单独可支撑小时（临时）
// 计算口径 / formula: xA=(CB−T)/(CB−CA)；Mix=xA·CA+(1−xA)·CB；h=min(SA/(Q·xA), SB/(Q·(1−xA)))
// 调用示例 / usage:
//   bOk := FC_DL_CementClinkerSiloBlendCalc(fSiloAT := 8000.0, fSiloAC3s := 58.0,
//           fSiloBT := 5000.0, fSiloBC3s := 51.0, fTargetC3s := 55.0, fDemandTph := 300.0,
//           fRatioA => fX, fBlendC3s => fMix, fRunHours => fH, iBlendClass => iC);
//   // 期望输出: fX=0.5714 fMix=55.00 fH=38.89 iC=2
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementClinkerSiloBlendCalc : BOOL
VAR_INPUT
    fSiloAT          : REAL                      ;  // A 库存量 t / Silo A stock
    fSiloAC3s        : REAL                      ;  // A 库 C3S % / Silo A C3S
    fSiloBT          : REAL                      ;  // B 库存量 t / Silo B stock
    fSiloBC3s        : REAL                      ;  // B 库 C3S % / Silo B C3S
    fTargetC3s       : REAL                      ;  // 目标 C3S % / Target C3S
    fDemandTph       : REAL                      ;  // 总喂料 t/h / Total feed rate
END_VAR
VAR_OUTPUT
    fRatioA          : REAL                      ;  // A 库配比 0~1 / Ratio of silo A
    fBlendC3s        : REAL                      ;  // 合成 C3S % / Blended C3S
    fRunHours        : REAL                      ;  // 可支撑运行小时 h / Runnable hours
    bFeasible        : BOOL                      ;  // 配比可解且物料够用 / Feasible
    iBlendClass      : INT                       ;  // 1 仅A 2 混合 3 仅B / Blend class
END_VAR
VAR
    nHoursB          : REAL                      ;  // B 库单独可支撑小时（临时） / Hours limited by silo B
END_VAR

IF (ABS(fSiloBC3s - fSiloAC3s) < 0.01) OR (fDemandTph <= 0.0) THEN
    fRatioA := 0.0; fBlendC3s := fSiloAC3s; fRunHours := 0.0;
    bFeasible := FALSE; iBlendClass := 0;
    FC_DL_CementClinkerSiloBlendCalc := FALSE;
    RETURN;
END_IF;

fRatioA := (fSiloBC3s - fTargetC3s) / (fSiloBC3s - fSiloAC3s);

IF fRatioA < 0.0 THEN
    fRatioA := 0.0; iBlendClass := 3;       // 仅用 B 库即可达标
ELSIF fRatioA > 1.0 THEN
    fRatioA := 1.0; iBlendClass := 1;       // 仅用 A 库即可达标
ELSE
    iBlendClass := 2;
END_IF;

fBlendC3s := fRatioA * fSiloAC3s + (1.0 - fRatioA) * fSiloBC3s;

IF fRatioA > 0.0 THEN
    fRunHours := fSiloAT / (fDemandTph * fRatioA);
    IF (1.0 - fRatioA) > 0.0 THEN
        nHoursB := fSiloBT / (fDemandTph * (1.0 - fRatioA));
        IF nHoursB < fRunHours THEN fRunHours := nHoursB; END_IF;
    END_IF;
ELSE
    fRunHours := fSiloBT / fDemandTph;
END_IF;

bFeasible := (ABS(fBlendC3s - fTargetC3s) < 0.05) AND (fRunHours > 2.0);

FC_DL_CementClinkerSiloBlendCalc := bFeasible;

END_FUNCTION
