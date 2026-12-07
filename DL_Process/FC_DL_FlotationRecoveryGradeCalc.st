(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlotationRecoveryGradeCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·选矿工艺
 * 功能 (Function)       :
 *   两产品（精矿/尾矿）金属平衡：回收率、尾矿品位与富集比：
 *      R = 精矿金属量/给矿金属量；尾矿品位由"金属量差 ÷ 质量差"反算（不是简单相减）。
 *      这是选厂每日金属平衡的原子级校核式：R + 尾矿损失 = 100%，
 *      若算出的尾矿品位为负，说明计量（皮带秤/浓度计）已失真，而不是"回收率超 100%"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 给矿 t/h 与品位 %、精矿 t/h 与品位 %；品位以百分数输入
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFeedTph         : REAL                       ｜ 给矿干量 t/h
// [IN  ] fFeedGradePct    : REAL                       ｜ 给矿品位 %
// [IN  ] fConcTph         : REAL                       ｜ 精矿干量 t/h
// [IN  ] fConcGradePct    : REAL                       ｜ 精矿品位 %
// [OUT ] fRecoveryPct     : REAL                       ｜ 回收率 %
// [OUT ] fTailingGradePct : REAL                       ｜ 尾矿品位 %
// [OUT ] fEnrichRatio     : REAL                       ｜ 富集比
// [OUT ] bMassBalanceBad  : BOOL                       ｜ 金属平衡失真（负品位）
// [OUT ] bRecoveryHigh    : BOOL                       ｜ 回收率>100%（计量异常）
// [LOC ] nMf              : REAL                       ｜ 给矿金属量 t/h
// [LOC ] nMc              : REAL                       ｜ 精矿金属量 t/h
// 计算口径 / formula: Mf=Qf·βf/100；Mc=Qc·βc/100；R=Mc/Mf；βt=(Mf−Mc)/(Qf−Qc)；富集比=βc/βf
// 调用示例 / usage:
//   bOk := FC_DL_FlotationRecoveryGradeCalc(fFeedTph := 150.0, fFeedGradePct := 0.9,
//           fConcTph := 6.0, fConcGradePct := 18.5, fRecoveryPct => fR,
//           fTailingGradePct => fTg, fEnrichRatio => fE);
//   // 期望输出: fR=82.22 fTg=0.1667 fE=20.56
// 扫描周期 / scan:  工艺参数或矿种切换时一次；纯函数无状态，可放 500 ms ~ 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FlotationRecoveryGradeCalc : BOOL
VAR_INPUT
    fFeedTph         : REAL                      ;  // 给矿干量 t/h / Feed rate
    fFeedGradePct    : REAL                      ;  // 给矿品位 % / Feed grade
    fConcTph         : REAL                      ;  // 精矿干量 t/h / Concentrate rate
    fConcGradePct    : REAL                      ;  // 精矿品位 % / Concentrate grade
END_VAR
VAR_OUTPUT
    fRecoveryPct     : REAL                      ;  // 回收率 % / Recovery
    fTailingGradePct : REAL                      ;  // 尾矿品位 % / Tailing grade
    fEnrichRatio     : REAL                      ;  // 富集比 / Enrichment ratio
    bMassBalanceBad  : BOOL                      ;  // 金属平衡失真（负品位） / Mass balance invalid
    bRecoveryHigh    : BOOL                      ;  // 回收率>100%（计量异常） / Recovery over 100%
END_VAR
VAR
    nMf              : REAL                      ;  // 给矿金属量 t/h / Metal in feed
    nMc              : REAL                      ;  // 精矿金属量 t/h / Metal in concentrate
END_VAR

IF (fFeedTph <= 0.0) OR (fFeedGradePct <= 0.0) OR (fConcTph >= fFeedTph) THEN
    fRecoveryPct := 0.0; fTailingGradePct := 0.0; fEnrichRatio := 0.0;
    bMassBalanceBad := TRUE; bRecoveryHigh := FALSE;
    FC_DL_FlotationRecoveryGradeCalc := FALSE;
    RETURN;
END_IF;

nMf := fFeedTph * fFeedGradePct / 100.0;
nMc := fConcTph * fConcGradePct / 100.0;

IF nMf <= 0.0 THEN
    bMassBalanceBad := TRUE;
    FC_DL_FlotationRecoveryGradeCalc := FALSE;
    RETURN;
END_IF;

fRecoveryPct := nMc / nMf * 100.0;
fTailingGradePct := (nMf - nMc) / (fFeedTph - fConcTph) * 100.0;
fEnrichRatio := fConcGradePct / fFeedGradePct;

bMassBalanceBad := fTailingGradePct < 0.0;
bRecoveryHigh   := fRecoveryPct > 100.0;

FC_DL_FlotationRecoveryGradeCalc := (bMassBalanceBad = FALSE) AND (bRecoveryHigh = FALSE);

END_FUNCTION
