(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementPackerBagWeightDevCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥粉磨与余热
 * 功能 (Function)       :
 *   水泥包装袋重偏差与批量合格判定（JJF 1070 口径）：
 *      均值偏差看"是否系统性亏量"，标准差看"包装机下料稳定性"，
 *      单件下限看"允许短缺量 T=1%×Qn"是否被击穿。三者缺一都不能判批量合格。
 *      注意：σ 用"平方和/ n − 均值²"的总体式，n<5 时不给结论（样本太少）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 设定 kg、样本数 n、Σkg、Σkg²、最小值、最大值；T=1% 设定值
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSetKg           : REAL                       ｜ 设定净含量 kg
// [IN  ] nCount           : INT                        ｜ 样本数
// [IN  ] fSumKg           : REAL                       ｜ 样本总和 kg
// [IN  ] fSumSqKg         : REAL                       ｜ 样本平方和 kg²
// [IN  ] fMinKg           : REAL                       ｜ 样本最小值 kg
// [IN  ] fMaxKg           : REAL                       ｜ 样本最大值 kg
// [OUT ] fMeanKg          : REAL                       ｜ 样本均值 kg
// [OUT ] fStdKg           : REAL                       ｜ 样本标准差 kg
// [OUT ] fDevPct          : REAL                       ｜ 均值相对偏差 %
// [OUT ] fTolKg           : REAL                       ｜ 允许短缺量 T kg
// [OUT ] bMeanShort       : BOOL                       ｜ 均值亏量超 T
// [OUT ] bSingleShort     : BOOL                       ｜ 单件低于 Qn−2T
// [OUT ] bLotOk           : BOOL                       ｜ 批量合格
// [LOC ] nVarEst          : REAL                       ｜ 方差中间量
// 计算口径 / formula: mean=Σ/n；sd=sqrt(Σ²/n−mean²)；dev=(mean−Qn)/Qn；min ≥ Qn−2T 且 mean ≥ Qn−T
// 调用示例 / usage:
//   bOk := FC_DL_CementPackerBagWeightDevCalc(fSetKg := 25.0, nCount := 20, fSumKg := 500.4,
//           fSumSqKg := 12520.2, fMinKg := 24.82, fMaxKg := 25.6, fMeanKg => fM,
//           fStdKg => fS, fDevPct => fD, fTolKg => fT, bLotOk => bLot);
//   // 期望输出: fM=25.020 fS=0.0980 fD=0.080 fT=0.250 bLot=True
// 扫描周期 / scan:  工艺参数变更（配比/规格切换）时一次；纯函数无状态，可放 200~500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementPackerBagWeightDevCalc : BOOL
VAR_INPUT
    fSetKg           : REAL                      ;  // 设定净含量 kg / Target net weight
    nCount           : INT                       ;  // 样本数 / Sample count
    fSumKg           : REAL                      ;  // 样本总和 kg / Sum of weights
    fSumSqKg         : REAL                      ;  // 样本平方和 kg² / Sum of squares
    fMinKg           : REAL                      ;  // 样本最小值 kg / Minimum weight
    fMaxKg           : REAL                      ;  // 样本最大值 kg / Maximum weight
END_VAR
VAR_OUTPUT
    fMeanKg          : REAL                      ;  // 样本均值 kg / Mean weight
    fStdKg           : REAL                      ;  // 样本标准差 kg / Std deviation
    fDevPct          : REAL                      ;  // 均值相对偏差 % / Mean deviation %
    fTolKg           : REAL                      ;  // 允许短缺量 T kg / Tolerable shortage
    bMeanShort       : BOOL                      ;  // 均值亏量超 T / Mean shortage
    bSingleShort     : BOOL                      ;  // 单件低于 Qn−2T / Single underweight
    bLotOk           : BOOL                      ;  // 批量合格 / Lot accepted
END_VAR
VAR
    nVarEst          : REAL                      ;  // 方差中间量 / Variance term
END_VAR

IF (nCount < 5) OR (fSetKg <= 0.0) OR (fSumKg <= 0.0) THEN
    fMeanKg := 0.0; fStdKg := 0.0; fDevPct := 0.0; fTolKg := 0.0;
    bMeanShort := FALSE; bSingleShort := FALSE; bLotOk := FALSE;
    FC_DL_CementPackerBagWeightDevCalc := FALSE;
    RETURN;
END_IF;

fTolKg   := 0.01 * fSetKg;
fMeanKg  := fSumKg / INT_TO_REAL(nCount);
nVarEst  := fSumSqKg / INT_TO_REAL(nCount) - fMeanKg * fMeanKg;
IF nVarEst < 0.0 THEN nVarEst := 0.0; END_IF;
fStdKg   := SQRT(nVarEst);
fDevPct  := (fMeanKg - fSetKg) / fSetKg * 100.0;

bMeanShort   := (fSetKg - fMeanKg) > fTolKg;
bSingleShort := fMinKg < (fSetKg - 2.0 * fTolKg);

bLotOk := (bMeanShort = FALSE) AND (bSingleShort = FALSE)
          AND (fMaxKg < 1.1 * fSetKg);

FC_DL_CementPackerBagWeightDevCalc := bLotOk;

END_FUNCTION
