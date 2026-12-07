(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumStackAlignTolerance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电中段
 * 功能 (Function)       :
 *   叠片对齐公差最坏情况累计与工序能力：
 *      最坏偏移 = |初始偏置| + 层数 × 单层偏移；能力指数 = 规格 / 最坏偏移。
 *      为什么用最坏情况而不是 RSS：叠片偏置是同向系统误差（同一吸嘴、同一相机），
 *      不服从随机分布，按均方根合成会把 40 层累计量低估 3 倍，隔膜包覆在角部先露白。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 24533（锂离子电池石墨类负极）、GB/T 31486（动力电池电性能）、P.-A. von Niederhäusern 卷绕力学与辊压压实公开文献、涂布模头厂商（EDI/Extrusion Dies）技术手册、ISO/TS 15066 相邻条款外的工艺章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 层数、单层偏移 µm、初始偏置 µm、规格 µm（单边）
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nLayer         : INT                        ｜ 叠片层数 1~200
// [IN  ] fPerLayerUm    : REAL                       ｜ 单层偏移 µm
// [IN  ] fBiasUm        : REAL                       ｜ 初始偏置 µm（可为负）
// [IN  ] fSpecUm        : REAL                       ｜ 单边规格 µm
// [OUT ] fWorstUm       : REAL                       ｜ 最坏累计偏移 µm
// [OUT ] fMeanShiftUm   : REAL                       ｜ 平均偏移 µm
// [OUT ] fCapability    : REAL                       ｜ 工序能力指数 spec/worst
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fAbsBias       : REAL                       ｜ 偏置绝对值 µm
// 计算口径 / formula: worst=|bias|+n·Δ；Cp=spec/worst
// 调用示例 / usage:
//   bV := FC_DL_LithiumStackAlignTolerance(nLayer := 40, fPerLayerUm := 3.0, fBiasUm := 10.0,
//                 fSpecUm := 200.0, fWorstUm => fW, fMeanShiftUm => fM, fCapability => fC, bOk => bOk);
//         // 最坏 130 µm；能力 1.54（合格）
// 扫描周期 / scan:  换型/换卷或工艺参数变更时一次；纯函数无状态，可放 200 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumStackAlignTolerance : BOOL
VAR_INPUT
    nLayer         : INT                       ;  // 叠片层数 1~200 / Number of stacked layers
    fPerLayerUm    : REAL                      ;  // 单层偏移 µm / Offset per layer
    fBiasUm        : REAL                      ;  // 初始偏置 µm（可为负） / Initial bias
    fSpecUm        : REAL                      ;  // 单边规格 µm / One-sided specification
END_VAR
VAR_OUTPUT
    fWorstUm       : REAL                      ;  // 最坏累计偏移 µm / Worst-case accumulated offset
    fMeanShiftUm   : REAL                      ;  // 平均偏移 µm / Mean shift
    fCapability    : REAL                      ;  // 工序能力指数 spec/worst / Capability index
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fAbsBias       : REAL                      ;  // 偏置绝对值 µm / Absolute bias
END_VAR
VAR CONSTANT
    DL_ST_CAP_MIN        : REAL       := 1.33          ;  // 能力指数下限 / Capability lower bound
END_VAR

(* 段 0：出口预置 *)
FC_DL_LithiumStackAlignTolerance := FALSE;
bOk := FALSE;
fWorstUm := 0.0; fMeanShiftUm := 0.0; fCapability := 0.0;

(* 段 1：全域闸 *)
IF (nLayer < 1) OR (nLayer > 200) THEN RETURN; END_IF;                 // 层数越界 / Layer count out of range
IF (fPerLayerUm < 0.0) OR (fPerLayerUm > 50.0) THEN RETURN; END_IF;    // 单层偏越界 / Per-layer out of range
IF (ABS(fBiasUm) > 300.0) THEN RETURN; END_IF;                         // 偏置越界 / Bias out of range
IF (fSpecUm < 20.0) OR (fSpecUm > 1000.0) THEN RETURN; END_IF;         // 规格越界 / Spec out of range

(* 段 2：累计与能力 *)
fAbsBias := ABS(fBiasUm);
fMeanShiftUm := fBiasUm + INT_TO_REAL(nLayer) * fPerLayerUm / 2.0;    // 线性累积的均值 / Mean of linear growth
fWorstUm := fAbsBias + INT_TO_REAL(nLayer) * fPerLayerUm;
IF fWorstUm <= 0.000001 THEN
    fCapability := 99.0;                                               // 零偏移视为无穷能力（钳位）/ Clamp
ELSE
    fCapability := fSpecUm / fWorstUm;
END_IF;

bOk := TRUE;
FC_DL_LithiumStackAlignTolerance := bOk;

END_FUNCTION
