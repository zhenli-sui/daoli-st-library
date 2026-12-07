(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdChainCompressorStage
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·冷链与冷库
 * 功能 (Function)       :
 *   压缩机组分级投切：按单机容量把总负荷折算成"该开几台"，并把每台实际负荷率
 *      算出来判喘振风险。多机头冷站的典型问题是负荷落在 30 % 时开 1 台（单机 30 %
 *      运行，接近喘振边界）还是开 2 台（各 15 %，更糟）——本件只回答"开几台后每台
 *      剩多少"，是否允许低负荷运行由调用方的喘振下限决定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE Handbook Refrigeration（冷库负荷与门洞渗透）、GB 50072 冷库设计规范、IARW 冷库运营指南、ISO 22005 食品链追溯、IEC 60068-2-38 温湿循环（温度完整性）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入总负荷率、可用机头数、喘振下限、单机容量占比；输出需投台数与单机负荷率
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLoadPct       : REAL                     ｜ 总负荷率 %
// [IN  ] nStages        : INT                      ｜ 可用机头数
// [IN  ] fMinLoadPct    : REAL                     ｜ 喘振下限 %
// [IN  ] fStageCapPct   : REAL                     ｜ 单机容量 %
// [OUT ] nNeed          : INT                      ｜ 需投台数
// [OUT ] fStepLoadPct   : REAL                     ｜ 单机负荷率 %
// [OUT ] bSurgeRisk     : BOOL                     ｜ 喘振风险
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fDiv           : REAL                     ｜ 台数中间量
// 计算口径 / formula:
//   台数 = ceil(负荷/单机容量)（钳到 1..N）；单机负荷率 = 负荷/台数；低于喘振下限判风险
// 调用示例 / usage:
//   r := FC_DL_ColdChainCompressorStage(fLoadPct := 75.0, nStages := 3, fMinLoadPct := 30.0,
//                fStageCapPct := 40.0, nNeed => 2, fStepLoadPct => 37.5,
//                bSurgeRisk => FALSE, bOk => TRUE);
//   // 75/40 向上取整开 2 台，单机 37.5 % 高于 30 % 喘振下限 → nNeed=2；fStepLoadPct=37.5；bSurgeRisk=FALSE；bOk=TRUE
// 扫描周期 / scan:  负荷变化或机头检修后调用（建议 30 s 周期），纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ColdChainCompressorStage : BOOL
VAR_INPUT
    fLoadPct       : REAL                      ;  // 总负荷率 % / Load percent
    nStages        : INT                       ;  // 可用机头数 / Compressors
    fMinLoadPct    : REAL                      ;  // 喘振下限 % / Surge min
    fStageCapPct   : REAL                      ;  // 单机容量 % / Stage capacity
END_VAR
VAR_OUTPUT
    nNeed          : INT                       ;  // 需投台数 / Needed
    fStepLoadPct   : REAL                      ;  // 单机负荷率 % / Per-unit load
    bSurgeRisk     : BOOL                      ;  // 喘振风险 / Surge risk
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fDiv           : REAL                      ;  // 台数中间量 / Div
END_VAR
VAR CONSTANT
    DL_CC_STAGE_MAX           : INT      := 8                ;  // 机头上限 / Stage max
    DL_CC_LOAD_MAX            : REAL     := 150.0            ;  // 负荷率上限 % / Load cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_ColdChainCompressorStage := FALSE;
nNeed := 0; fStepLoadPct := 0.0; bSurgeRisk := FALSE; bOk := FALSE;

(* 段 1：域闸 *)
IF (nStages < 1) OR (nStages > DL_CC_STAGE_MAX) THEN RETURN; END_IF;
IF (fLoadPct < 0.0) OR (fLoadPct > DL_CC_LOAD_MAX) THEN RETURN; END_IF;
IF (fStageCapPct <= 0.0) OR (fStageCapPct > 100.0) THEN RETURN; END_IF;
IF (fMinLoadPct < 0.0) OR (fMinLoadPct >= 100.0) THEN RETURN; END_IF;

(* 段 2：向上取整得台数（负荷为 0 时不投机） *)
IF fLoadPct <= 0.0 THEN
    nNeed := 0;
    fStepLoadPct := 0.0;
    bSurgeRisk := FALSE;
    bOk := TRUE;
    FC_DL_ColdChainCompressorStage := TRUE;
    RETURN;
END_IF;

fDiv := fLoadPct / fStageCapPct;
nNeed := REAL_TO_INT(fDiv);
IF INT_TO_REAL(nNeed) < fDiv THEN nNeed := nNeed + 1; END_IF;
IF nNeed > nStages THEN nNeed := nStages; END_IF;
IF nNeed < 1 THEN nNeed := 1; END_IF;

(* 段 3：单机负荷率与喘振判据 *)
fStepLoadPct := fLoadPct / INT_TO_REAL(nNeed);
bSurgeRisk := fStepLoadPct < fMinLoadPct;

bOk := TRUE;
FC_DL_ColdChainCompressorStage := bSurgeRisk;
END_FUNCTION
