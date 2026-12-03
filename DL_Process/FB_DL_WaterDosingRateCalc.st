(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterDosingRateCalc
 * 类型 (Type)           : FB（无状态换算，每扫描刷新）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 水处理加药量换算：由「处理流量 + 目标投加浓度(ppm) + 商品药剂
 *                         有效浓度」算出计量泵应有的体积流量与当日耗药量。把「ppm 该开
 *                         多少升/小时」这道现场最常算错的题固化成一块，避免每班靠经验
 *                         心算、批次间投加量漂移。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50013《室外给水设计标准》加药
 *                         章节的投加量计算式、HJ 2006《污水混凝沉淀处理工程技术规范》
 *                         对投加率（mg/L）的表述，以及量纲换算 1 mg/L × 1 m³ = 1 g；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         全程 LREAL，零厂商方言。
 * 接口约定 (Contract)   : fStockPct 为质量百分比（如 10% 次氯酸钠填 10.0），母液密度按
 *                         1.0 kg/L 计——这是本块唯一的有量纲假设，密度偏差 >5%（如
 *                         浓硫酸 1.84）时须由调用方先折算等效百分比。任一入参非法
 *                         （流量<0、浓度≤0、投加率<0）置 bErr 并输出 0，绝不外推。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL  ｜ 使能；FALSE 时输出 0 且不置错
// [IN   ] fFlowM3h  : LREAL ｜ 当前处理流量 m³/h（进水或出水流量计，标明取哪一个）
// [IN   ] fDosePpm  : LREAL ｜ 目标投加浓度 mg/L（= g/m³ = ppm，按有效成分计）
// [IN   ] fStockPct : LREAL ｜ 商品药剂有效成分质量百分比，如 10.0 表示 10%
// [OUT  ] fStockLph : LREAL ｜ 计量泵应输出的母液体积流量 L/h
// [OUT  ] fDayKg    : LREAL ｜ 按当前工况推算的日耗药量 kg/d（有效成分）
// [OUT  ] fHourKg   : LREAL ｜ 当前小时耗药量 kg/h（有效成分）
// [OUT  ] bErr      : BOOL  ｜ TRUE = 入参非法，输出不可用
// 计算口径 / formula: 有效成分 kg/h = Q(m³/h) × dose(mg/L) ÷ 1000；
//   母液 L/h = 有效成分 kg/h ÷ (stockPct/100) ÷ 1.0(kg/L)
// 调用示例 / usage: fbDose(bEn := TRUE, fFlowM3h := 320.0, fDosePpm := 3.0,
//   fStockPct := 10.0); fPumpSp := fbDose.fStockLph;   // 约 9.6 L/h
// 扫描周期 / scan:  每扫描或每次流量/设定变化时调用；纯换算无内部状态，可放慢速任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterDosingRateCalc
VAR_INPUT
    bEn       : BOOL;
    fFlowM3h  : LREAL;
    fDosePpm  : LREAL;
    fStockPct : LREAL;
END_VAR
VAR_OUTPUT
    fStockLph : LREAL;
    fDayKg    : LREAL;
    fHourKg   : LREAL;
    bErr      : BOOL;
END_VAR
VAR
    fKgH : LREAL;
    fFrac : LREAL;
END_VAR

fStockLph := 0.0;
fDayKg := 0.0;
fHourKg := 0.0;
bErr := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF (fFlowM3h < 0.0) OR (fDosePpm < 0.0) OR (fStockPct <= 0.0) OR (fStockPct > 100.0) THEN
    bErr := TRUE;
    RETURN;
END_IF;

fKgH := fFlowM3h * fDosePpm / 1000.0;            (* mg/L × m³/h → kg/h *)
fFrac := fStockPct / 100.0;

fHourKg := fKgH;
fDayKg := fKgH * 24.0;
fStockLph := fKgH / fFrac;                       (* 密度按 1.0 kg/L *)

END_FUNCTION_BLOCK
