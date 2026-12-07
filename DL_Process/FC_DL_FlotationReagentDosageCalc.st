(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlotationReagentDosageCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   浮选药剂质量单耗（g/t）折商品溶液体积流量：
 *      单耗是工艺指标（g/t 干矿），加药泵要的是 L/h，中间必须过一道"配液浓度 × 密度"。
 *      现场最常见的错误是拿单耗乘湿矿量——水量会把药量放大约 25%~40%，
 *      表现为"泡沫发粘、精矿品位掉"，而操作员往往继续加药，越加越坏。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 干矿 t/h、单耗 g/t、配液浓度 %、溶液密度 kg/L
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fDryFeedTph      : REAL                       ｜ 干矿处理量 t/h
// [IN  ] fDosageGt        : REAL                       ｜ 药剂单耗 g/t（干基）
// [IN  ] fSolutionPct     : REAL                       ｜ 配液浓度 %
// [IN  ] fDensityKgL      : REAL                       ｜ 溶液密度 kg/L
// [IN  ] fPumpMaxLph      : REAL                       ｜ 加药泵上限 L/h
// [OUT ] fReagentKgH      : REAL                       ｜ 纯药剂质量 kg/h
// [OUT ] fSolutionLph     : REAL                       ｜ 商品溶液 L/h
// [OUT ] fPerMinMl        : REAL                       ｜ 每分钟 mL（校泵用）
// [OUT ] bOverCap         : BOOL                       ｜ 超加药泵上限
// 计算口径 / formula: m=Q·g/1000；V=m/(c/100)/ρ；超出泵上限时 bOverCap
// 调用示例 / usage:
//   bOk := FC_DL_FlotationReagentDosageCalc(fDryFeedTph := 150.0, fDosageGt := 120.0,
//           fSolutionPct := 5.0, fDensityKgL := 1.0, fPumpMaxLph := 500.0,
//           fReagentKgH => fM, fSolutionLph => fV, fPerMinMl => fMl);
//   // 期望输出: fM=18.00 fV=360.0 fMl=6000
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FlotationReagentDosageCalc : BOOL
VAR_INPUT
    fDryFeedTph      : REAL                      ;  // 干矿处理量 t/h / Dry ore feed rate
    fDosageGt        : REAL                      ;  // 药剂单耗 g/t（干基） / Reagent dosage per dry tonne
    fSolutionPct     : REAL                      ;  // 配液浓度 % / Solution concentration
    fDensityKgL      : REAL                      ;  // 溶液密度 kg/L / Solution density
    fPumpMaxLph      : REAL                      ;  // 加药泵上限 L/h / Pump capacity
END_VAR
VAR_OUTPUT
    fReagentKgH      : REAL                      ;  // 纯药剂质量 kg/h / Reagent mass flow
    fSolutionLph     : REAL                      ;  // 商品溶液 L/h / Solution volume flow
    fPerMinMl        : REAL                      ;  // 每分钟 mL（校泵用） / Millilitres per minute
    bOverCap         : BOOL                      ;  // 超加药泵上限 / Exceeds pump capacity
END_VAR

IF (fDryFeedTph <= 0.0) OR (fSolutionPct <= 0.0) OR (fDensityKgL <= 0.0) THEN
    fReagentKgH := 0.0; fSolutionLph := 0.0; fPerMinMl := 0.0; bOverCap := FALSE;
    FC_DL_FlotationReagentDosageCalc := FALSE;
    RETURN;
END_IF;

fReagentKgH  := fDryFeedTph * fDosageGt / 1000.0;
fSolutionLph := fReagentKgH / (fSolutionPct / 100.0) / fDensityKgL;
fPerMinMl    := fSolutionLph * 1000.0 / 60.0;

bOverCap := (fPumpMaxLph > 0.0) AND (fSolutionLph > fPumpMaxLph);

FC_DL_FlotationReagentDosageCalc := (bOverCap = FALSE) AND (fSolutionLph > 0.0);

END_FUNCTION
