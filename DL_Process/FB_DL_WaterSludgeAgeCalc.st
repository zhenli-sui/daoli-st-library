(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WaterSludgeAgeCalc
 * 类型 (Type)           : FB（物料平衡换算 + 阈值判定，跨周期无状态）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 活性污泥法污泥龄（SRT，泥龄）在线计算：由曝气池污泥总量与
 *                         每日排泥、出水带出的污泥量之比得出实际泥龄，并按上下限给出
 *                         偏短/偏长判定。泥龄偏短则硝化菌流失（氨氮超标），偏长则污泥
 *                         膨胀与能耗上升——这是污水厂最核心的一个运行指标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50014《室外排水设计标准》活性
 *                         污泥法章节的泥龄定义 SRT = 曝气池污泥量 / 每日剩余污泥量，
 *                         以及 HJ 2006 对污泥回流与排放的运行要求；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         全程 LREAL，单位在参数说明里显式写明，零厂商方言。
 * 接口约定 (Contract)   : 分母（排泥 + 出水带出污泥）为 0 时判「无排泥」，返回 -1 并置
 *                         bNoWaste（此时泥龄数学上无穷大，不能报一个大数骗人）。
 *                         所有浓度须同一口径（MLSS 与 MLSSw 均为 mg/L，TSSe 为 mg/L），
 *                         单位一致时质量单位可约去，故本块不做单位换算。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn      : BOOL  ｜ 使能；FALSE 时输出 0
// [IN   ] fMLSS    : LREAL ｜ 曝气池混合液悬浮固体浓度 mg/L
// [IN   ] fVolume  : LREAL ｜ 曝气池有效容积 m³
// [IN   ] fQw      : LREAL ｜ 剩余污泥排放流量 m³/d
// [IN   ] fMLSSw   : LREAL ｜ 排放污泥浓度 mg/L（回流污泥或浓缩后污泥）
// [IN   ] fQe      : LREAL ｜ 出水流量 m³/d
// [IN   ] fTSSe    : LREAL ｜ 出水悬浮固体浓度 mg/L
// [IN   ] fSRTMin  : LREAL ｜ 泥龄下限 d（如硝化要求 ≥ 8 d）
// [IN   ] fSRTMax  : LREAL ｜ 泥龄上限 d（如 ≥ 20 d 提示污泥老化）
// [OUT  ] fSRT     : LREAL ｜ 实际泥龄 d；无排泥时为 -1
// [OUT  ] fMassKg  : LREAL ｜ 曝气池污泥总量 kg（干固体）
// [OUT  ] fWasteKgD : LREAL ｜ 每日污泥排出量 kg/d（排泥 + 出水带出）
// [OUT  ] bLow     : BOOL  ｜ TRUE = 泥龄低于下限（硝化风险）
// [OUT  ] bHigh    : BOOL  ｜ TRUE = 泥龄高于上限（老化/膨胀风险）
// [OUT  ] bNoWaste : BOOL  ｜ TRUE = 无排泥（分母为 0），泥龄不可计算
// 计算口径 / formula: 污泥总量 M = MLSS(mg/L) × V(m³) / 1000 → kg；
//   排出量 W = (Qw·MLSSw + Qe·TSSe) / 1000 → kg/d；SRT = M / W（d）
// 调用示例 / usage: fbSRT(bEn := TRUE, fMLSS := 3200.0, fVolume := 4000.0, fQw := 220.0,
//   fMLSSw := 8000.0, fQe := 9800.0, fTSSe := 12.0, fSRTMin := 8.0, fSRTMax := 20.0);
//   IF fbSRT.bLow THEN bAddCarbon := TRUE; END_IF;
// 扫描周期 / scan:  建议 1min~1h 调用一次（泥龄是日尺度量），无需高频刷新
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_WaterSludgeAgeCalc
VAR_INPUT
    bEn     : BOOL;
    fMLSS   : LREAL;
    fVolume : LREAL;
    fQw     : LREAL;
    fMLSSw  : LREAL;
    fQe     : LREAL;
    fTSSe   : LREAL;
    fSRTMin : LREAL;
    fSRTMax : LREAL;
END_VAR
VAR_OUTPUT
    fSRT     : LREAL;
    fMassKg  : LREAL;
    fWasteKgD : LREAL;
    bLow     : BOOL;
    bHigh    : BOOL;
    bNoWaste : BOOL;
END_VAR
VAR
    fM   : LREAL;
    fW   : LREAL;
    fSrt : LREAL;
END_VAR

fSRT := 0.0;
fMassKg := 0.0;
fWasteKgD := 0.0;
bLow := FALSE;
bHigh := FALSE;
bNoWaste := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF (fMLSS < 0.0) OR (fVolume < 0.0) OR (fQw < 0.0) OR (fMLSSw < 0.0) OR (fQe < 0.0) OR (fTSSe < 0.0) THEN
    bNoWaste := TRUE;                            (* 入参异常按不可计算处理，不给假数 *)
    fSRT := -1.0;
    RETURN;
END_IF;

fM := fMLSS * fVolume / 1000.0;                  (* mg/L × m³ → kg *)
fW := (fQw * fMLSSw + fQe * fTSSe) / 1000.0;     (* → kg/d *)

fMassKg := fM;
fWasteKgD := fW;

IF fW <= 0.000001 THEN
    bNoWaste := TRUE;
    fSRT := -1.0;                                (* 无排泥：泥龄趋于无穷，不造假数 *)
    RETURN;
END_IF;

fSrt := fM / fW;
fSRT := fSrt;

IF (fSRTMin > 0.0) AND (fSrt < fSRTMin) THEN
    bLow := TRUE;
END_IF;
IF (fSRTMax > 0.0) AND (fSrt > fSRTMax) THEN
    bHigh := TRUE;
END_IF;

END_FUNCTION_BLOCK
