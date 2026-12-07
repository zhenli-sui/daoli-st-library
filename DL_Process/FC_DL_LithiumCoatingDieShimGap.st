(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumCoatingDieShimGap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   挤压涂布模头垫片间隙与湿膜厚度、泵供量换算：
 *      湿膜 = 干膜/固含；垫片间隙 = 湿膜 × 流变修正系数（1.05~1.35，随浆料黏度与涂布速度上升）。
 *      为什么间隙不能直接等于湿膜：狭缝出口有挤出胀大与剪切稀化，间隙=湿膜会让实际湿厚偏薄 10%~20%，
 *      现场表现为"算好的面密度总是偏低、只能靠降速凑"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 干膜 µm、固含 %、修正系数无量纲、车速 m/min、涂布宽 mm
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fDryThkUm      : REAL                       ｜ 目标干膜厚度 µm
// [IN  ] fSolidsPct     : REAL                       ｜ 浆料固含量 %
// [IN  ] fShimFactor    : REAL                       ｜ 流变修正系数 1.0~1.5
// [IN  ] fSpeedMpm      : REAL                       ｜ 涂布速度 m/min
// [IN  ] fWidthMm       : REAL                       ｜ 涂布宽度 mm
// [OUT ] fWetThkUm      : REAL                       ｜ 湿膜厚度 µm
// [OUT ] fShimGapUm     : REAL                       ｜ 建议垫片间隙 µm
// [OUT ] fFlowLmin      : REAL                       ｜ 泵供量 L/min
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fVolMm3min     : REAL                       ｜ 体积流量 mm³/min
// 计算口径 / formula: wet=dry/(S/100)；gap=wet·k；Q=wet·w·v（mm³/min → L/min）
// 调用示例 / usage:
//   bV := FC_DL_LithiumCoatingDieShimGap(fDryThkUm := 100.0, fSolidsPct := 60.0, fShimFactor := 1.15,
//                 fSpeedMpm := 30.0, fWidthMm := 800.0,
//                 fWetThkUm => fW, fShimGapUm => fG, fFlowLmin => fQ, bOk => bOk);
//         // 湿膜 166.7 µm；间隙 191.7 µm；供料 4.0 L/min
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumCoatingDieShimGap : BOOL
VAR_INPUT
    fDryThkUm      : REAL                      ;  // 目标干膜厚度 µm / Target dry thickness
    fSolidsPct     : REAL                      ;  // 浆料固含量 % / Slurry solids content
    fShimFactor    : REAL                      ;  // 流变修正系数 1.0~1.5 / Rheological correction factor
    fSpeedMpm      : REAL                      ;  // 涂布速度 m/min / Coating speed
    fWidthMm       : REAL                      ;  // 涂布宽度 mm / Coating width
END_VAR
VAR_OUTPUT
    fWetThkUm      : REAL                      ;  // 湿膜厚度 µm / Wet film thickness
    fShimGapUm     : REAL                      ;  // 建议垫片间隙 µm / Recommended shim gap
    fFlowLmin      : REAL                      ;  // 泵供量 L/min / Required slurry flow
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fVolMm3min     : REAL                      ;  // 体积流量 mm³/min / Volumetric flow
END_VAR
VAR CONSTANT
    DL_DIE_MM3_PER_L     : REAL       := 1000000.0     ;  // mm³/L 换算 / Cubic millimetres per litre
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumCoatingDieShimGap := FALSE;
bOk := FALSE;
fWetThkUm := 0.0; fShimGapUm := 0.0; fFlowLmin := 0.0;

(* 段 1：全域闸 *)
IF (fDryThkUm < 10.0) OR (fDryThkUm > 400.0) THEN RETURN; END_IF;      // 干膜越界 / Dry thickness out of range
IF (fSolidsPct < 25.0) OR (fSolidsPct > 85.0) THEN RETURN; END_IF;     // 固含越界 / Solids out of range
IF (fShimFactor < 1.0) OR (fShimFactor > 1.5) THEN RETURN; END_IF;     // 修正系数越界 / Factor out of range
IF (fSpeedMpm < 1.0) OR (fSpeedMpm > 150.0) THEN RETURN; END_IF;       // 车速越界 / Speed out of range
IF (fWidthMm < 50.0) OR (fWidthMm > 1800.0) THEN RETURN; END_IF;       // 涂宽越界 / Width out of range

(* 段 2：湿膜与间隙 *)
fWetThkUm := fDryThkUm / (fSolidsPct / 100.0);
fShimGapUm := fWetThkUm * fShimFactor;

(* 段 3：体积流量（µm·mm·m/min 数值上等于 mm³/min） *)
fVolMm3min := fWetThkUm * fWidthMm * fSpeedMpm;
fFlowLmin := fVolMm3min / DL_DIE_MM3_PER_L;

bOk := TRUE;
FC_DL_LithiumCoatingDieShimGap := bOk;

END_FUNCTION
