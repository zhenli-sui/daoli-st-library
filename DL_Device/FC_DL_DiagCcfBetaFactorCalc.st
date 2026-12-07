(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagCcfBetaFactorCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·功能安全
 * 功能 (Function)       :
 *   共因失效 β 因子对 1oo2 冗余的净影响（独立项 vs 共因项分解）：
 *      共因项 = β·λDU·(T/2+MTTR)，独立项 = (λDU·T)²/3 + λDU·MTTR。
 *      输出共因占比与"再增加通道的边际收益"：共因占比 >50% 时第三通道几乎无效，
 *      应把投资从"加通道"转到"改多样性（不同传感器原理/不同厂家）"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : β、λDU /h、证明测试间隔 h、MTTR h、通道数（仅用于判边际收益）
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fBetaFactor      : REAL                       ｜ 共因 β 因子
// [IN  ] fLambdaDuPerH    : REAL                       ｜ λDU /h
// [IN  ] fProofIntervalH  : REAL                       ｜ 证明测试间隔 h
// [IN  ] fMtthH           : REAL                       ｜ MTTR h
// [IN  ] nChannels        : INT                        ｜ 并行通道数（2~3）
// [OUT ] fPfdIndep        : REAL                       ｜ 独立项 PFD
// [OUT ] fPfdCcf          : REAL                       ｜ 共因项 PFD
// [OUT ] fCcfShare        : REAL                       ｜ 共因占比 0~1
// [OUT ] bThirdChannelUseless : BOOL                       ｜ 第三通道无效（占比>50%）
// [OUT ] bBetaHigh        : BOOL                       ｜ β 偏高（>0.1）
// [LOC ] nMt3             : REAL                       ｜ 钳位 MTTR h
// [LOC ] nTi              : REAL                       ｜ 单通道不可用度
// 计算口径 / formula: t=λ(T/2+M)；CCF=βt；IND=t²/3+λM；share=CCF/(CCF+IND)
// 调用示例 / usage:
//   bOk := FC_DL_DiagCcfBetaFactorCalc(fBetaFactor := 0.05, fLambdaDuPerH := 2.0E-6,
//           fProofIntervalH := 8760.0, fMtthH := 8.0, nChannels := 2,
//           fPfdIndep => fInd, fPfdCcf => fCcf, fCcfShare => fSh);
//   // 期望输出: fInd=4.167e-05 fCcf=4.388e-04 fSh=0.913
// 扫描周期 / scan:  证明测试/配置变更或每小时评估一次；纯函数带上一周期输入，可放 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagCcfBetaFactorCalc : BOOL
VAR_INPUT
    fBetaFactor      : REAL                      ;  // 共因 β 因子 / Beta factor
    fLambdaDuPerH    : REAL                      ;  // λDU /h / Dangerous undetected rate
    fProofIntervalH  : REAL                      ;  // 证明测试间隔 h / Proof test interval
    fMtthH           : REAL                      ;  // MTTR h / Mean time to repair
    nChannels        : INT                       ;  // 并行通道数（2~3） / Channel count
END_VAR
VAR_OUTPUT
    fPfdIndep        : REAL                      ;  // 独立项 PFD / Independent term
    fPfdCcf          : REAL                      ;  // 共因项 PFD / CCF term
    fCcfShare        : REAL                      ;  // 共因占比 0~1 / CCF share
    bThirdChannelUseless : BOOL                      ;  // 第三通道无效（占比>50%） / Third channel ineffective
    bBetaHigh        : BOOL                      ;  // β 偏高（>0.1） / Beta high
END_VAR
VAR
    nMt3             : REAL                      ;  // 钳位 MTTR h / Clamped MTTR
    nTi              : REAL                      ;  // 单通道不可用度 / Per-channel unavailability
END_VAR

IF (fLambdaDuPerH <= 0.0) OR (fProofIntervalH <= 0.0) THEN
    fPfdIndep := 1.0; fPfdCcf := 0.0; fCcfShare := 0.0;
    bThirdChannelUseless := FALSE; bBetaHigh := FALSE;
    FC_DL_DiagCcfBetaFactorCalc := FALSE;
    RETURN;
END_IF;

nMt3 := fMtthH;
IF nMt3 < 0.0 THEN nMt3 := 0.0; END_IF;

nTi := fLambdaDuPerH * (fProofIntervalH / 2.0 + nMt3);
fPfdCcf := fBetaFactor * nTi;
fPfdIndep := nTi * nTi / 3.0 + fLambdaDuPerH * nMt3;

IF (fPfdCcf + fPfdIndep) > 0.0 THEN
    fCcfShare := fPfdCcf / (fPfdCcf + fPfdIndep);
ELSE
    fCcfShare := 0.0;
END_IF;

bThirdChannelUseless := (fCcfShare > 0.5) AND (nChannels >= 3);
bBetaHigh := fBetaFactor > 0.1;

FC_DL_DiagCcfBetaFactorCalc := bThirdChannelUseless = FALSE;

END_FUNCTION
