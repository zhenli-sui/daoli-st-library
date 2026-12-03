(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterCoagulantDosing
 * 类型 (Type)           : FB（浊度—投加率配比 + 温度修正，无状态换算）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 混凝剂（PAC/PFS）投加量计算：以基准浊度下的基准投加率为锚点，
 *                         按实测浊度做平方根标度修正，再叠加水温修正（低温絮凝慢，需增药），
 *                         最后钳到上限并算出计量泵体积流量。把「凭手感加药」变成可追溯的
 *                         公式，是出厂水浊度稳定与药剂成本可控的共同前提。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50013《室外给水设计标准》混凝
 *                         章节的投加量确定方法（烧杯试验定基准、按浊度调整）、HJ 2006
 *                         对混凝剂投加的规定，以及混凝动力学中「投加量随浊度次线性增长」
 *                         的通行工程近似（平方根标度）；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅用 SQRT 与四则运算，零厂商方言。
 * 接口约定 (Contract)   : 平方根标度只适用于「同一水源、同一药剂」的工况内插，跨水源必须
 *                         重新做烧杯试验定 fDoseRef；本块不做此判断，只在参数说明里约束。
 *                         任一入参非法（浊度<0、基准浊度≤0、基准投加率≤0、水温超 -5..60℃）
 *                         置 bErr 并输出 0，不外推。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL  ｜ 使能；FALSE 时输出 0
// [IN   ] fTurbidity : LREAL ｜ 实测原水浊度 NTU
// [IN   ] fTurbRef  : LREAL ｜ 基准浊度 NTU（做烧杯试验时的浊度）
// [IN   ] fDoseRef  : LREAL ｜ 基准浊度下的基准投加率 mg/L（烧杯试验结论）
// [IN   ] fFlow     : LREAL ｜ 处理流量 m³/h
// [IN   ] fTemp     : LREAL ｜ 原水温度 ℃
// [IN   ] fTempRef  : LREAL ｜ 基准温度 ℃（通常 20）
// [IN   ] fTempCoef : LREAL ｜ 温度修正系数 %/℃，如 1.5 表示每低 1℃ 增药 1.5%
// [IN   ] fStockPct : LREAL ｜ 商品药液有效成分百分比，如 10.0
// [IN   ] fMaxDose  : LREAL ｜ 投加率上限 mg/L（防止浊度尖峰把药加爆）
// [OUT  ] fDoseMgL : LREAL ｜ 修正后的投加率 mg/L
// [OUT  ] fPumpLph : LREAL ｜ 计量泵体积流量 L/h（密度按 1.0 kg/L）
// [OUT  ] bAtMax   : BOOL  ｜ TRUE = 投加率已钳到上限
// [OUT  ] bErr     : BOOL  ｜ TRUE = 入参非法，输出不可用
// 计算口径 / formula: dose = fDoseRef · sqrt(turb/turbRef) · (1 + fTempCoef/100·(fTempRef - fTemp))；
//   钳到 [0, fMaxDose]；泵流量 = flow·dose/1000 ÷ (stockPct/100)
// 调用示例 / usage: fbCo(bEn := TRUE, fTurbidity := 42.0, fTurbRef := 30.0, fDoseRef := 18.0,
//   fFlow := 800.0, fTemp := 9.0, fTempRef := 20.0, fTempCoef := 1.5, fStockPct := 10.0,
//   fMaxDose := 45.0); fPacPump := fbCo.fPumpLph;
// 扫描周期 / scan:  建议 1~10s 调用一次（浊度与流量都是缓变量），无需高速任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterCoagulantDosing
VAR_INPUT
    bEn        : BOOL;
    fTurbidity : LREAL;
    fTurbRef   : LREAL;
    fDoseRef   : LREAL;
    fFlow      : LREAL;
    fTemp      : LREAL;
    fTempRef   : LREAL;
    fTempCoef  : LREAL;
    fStockPct  : LREAL;
    fMaxDose   : LREAL;
END_VAR
VAR_OUTPUT
    fDoseMgL : LREAL;
    fPumpLph : LREAL;
    bAtMax   : BOOL;
    bErr     : BOOL;
END_VAR
VAR
    fRatio : LREAL;
    fDose  : LREAL;
    fKt    : LREAL;
    fFrac  : LREAL;
END_VAR

fDoseMgL := 0.0;
fPumpLph := 0.0;
bAtMax := FALSE;
bErr := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF (fTurbidity < 0.0) OR (fTurbRef <= 0.0) OR (fDoseRef <= 0.0) OR
   (fFlow < 0.0) OR (fStockPct <= 0.0) OR (fStockPct > 100.0) OR
   (fTemp < -5.0) OR (fTemp > 60.0) THEN
    bErr := TRUE;
    RETURN;
END_IF;

fRatio := fTurbidity / fTurbRef;
fDose := fDoseRef * SQRT(fRatio);

fKt := 1.0 + (fTempCoef / 100.0) * (fTempRef - fTemp);
IF fKt < 0.2 THEN
    fKt := 0.2;                                  (* 温度修正下限：防止极端参数把药量算成负 *)
END_IF;
fDose := fDose * fKt;

IF (fMaxDose > 0.0) AND (fDose > fMaxDose) THEN
    fDose := fMaxDose;
    bAtMax := TRUE;
END_IF;

IF fDose < 0.0 THEN
    fDose := 0.0;
END_IF;

fFrac := fStockPct / 100.0;
fDoseMgL := fDose;
fPumpLph := (fFlow * fDose / 1000.0) / fFrac;

END_FUNCTION_BLOCK
