(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperBrokeRatioCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   损纸率与回用平衡：
 *      损纸率 = 损纸量/产量；可回用量 = 损纸量 × 回用率；净浆耗 = 浆料需求 − 可回用量。
 *      为什么净浆耗要用回用量而不是损纸量：湿部损纸只能部分回用（复卷/切纸损纸回用率高，
 *      涂布损纸受涂料污染回用率低），按 100% 回用算会低估外购浆 10%~20%。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 产量/损纸/浆耗 t/d、回用率 %
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fProdTd        : REAL                       ｜ 日产量 t/d
// [IN  ] fBrokeTd       : REAL                       ｜ 日损纸量 t/d
// [IN  ] fReusePct      : REAL                       ｜ 损纸回用率 %
// [IN  ] fPulpDemandTd  : REAL                       ｜ 日浆料需求 t/d
// [OUT ] fBrokePct      : REAL                       ｜ 损纸率 %
// [OUT ] fReuseTd       : REAL                       ｜ 可回用量 t/d
// [OUT ] fNetPulpTd     : REAL                       ｜ 净外购浆 t/d
// [OUT ] bHigh          : BOOL                       ｜ 损纸率 > 8%
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fReuse         : REAL                       ｜ 回用量中间值 t/d
// 计算口径 / formula: b=W/P·100；W_re=W·η；P_net=D−W_re
// 调用示例 / usage:
//   bV := FC_DL_PaperBrokeRatioCalc(fProdTd := 500.0, fBrokeTd := 25.0, fReusePct := 90.0,
//                 fPulpDemandTd := 480.0, fBrokePct => fB, fReuseTd => fR, fNetPulpTd => fN,
//                 bHigh => bH, bOk => bOk);
//         // 损纸率 5.0%；回用 22.5 t/d；净浆耗 457.5 t/d
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperBrokeRatioCalc : BOOL
VAR_INPUT
    fProdTd        : REAL                      ;  // 日产量 t/d / Daily production
    fBrokeTd       : REAL                      ;  // 日损纸量 t/d / Daily broke
    fReusePct      : REAL                      ;  // 损纸回用率 % / Broke reuse ratio
    fPulpDemandTd  : REAL                      ;  // 日浆料需求 t/d / Daily pulp demand
END_VAR
VAR_OUTPUT
    fBrokePct      : REAL                      ;  // 损纸率 % / Broke ratio
    fReuseTd       : REAL                      ;  // 可回用量 t/d / Reusable broke
    fNetPulpTd     : REAL                      ;  // 净外购浆 t/d / Net purchased pulp
    bHigh          : BOOL                      ;  // 损纸率 > 8% / High broke ratio flag
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fReuse         : REAL                      ;  // 回用量中间值 t/d / Reuse intermediate
END_VAR
VAR CONSTANT
    DL_BROKE_MAX         : REAL       := 8.0           ;  // 损纸率考核上限 % / Broke ratio limit
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperBrokeRatioCalc := FALSE;
bOk := FALSE; bHigh := FALSE;
fBrokePct := 0.0; fReuseTd := 0.0; fNetPulpTd := 0.0;

(* 段 1：全域闸 *)
IF (fProdTd < 10.0) OR (fProdTd > 5000.0) THEN RETURN; END_IF;        // 产量越界 / Production out of range
IF (fBrokeTd < 0.0) OR (fBrokeTd > fProdTd) THEN RETURN; END_IF;      // 损纸量非法 / Broke out of range
IF (fReusePct < 0.0) OR (fReusePct > 100.0) THEN RETURN; END_IF;      // 回用率越界 / Reuse ratio out of range
IF (fPulpDemandTd < 0.0) OR (fPulpDemandTd > 6000.0) THEN RETURN; END_IF;  // 浆耗越界 / Pulp demand out of range

(* 段 2：损纸率与回用 *)
IF fProdTd > 0.0 THEN
    fBrokePct := fBrokeTd / fProdTd * 100.0;
END_IF;
fReuse := fBrokeTd * fReusePct / 100.0;
fReuseTd := fReuse;
fNetPulpTd := fPulpDemandTd - fReuse;
IF fNetPulpTd < 0.0 THEN fNetPulpTd := 0.0; END_IF;                  // 负值钳位 / Clamp to zero

bHigh := fBrokePct > DL_BROKE_MAX;
bOk := TRUE;
FC_DL_PaperBrokeRatioCalc := bOk;

END_FUNCTION
