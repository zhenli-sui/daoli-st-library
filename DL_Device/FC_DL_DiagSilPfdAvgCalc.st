(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSilPfdAvgCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·功能安全
 * 功能 (Function)       :
 *   SIL 回路 PFDavg 计算（1oo1 / 1oo2 / 2oo3 三选一，含 β 共因项）：
 *      单通道平均不可用度 = λDU·(T/2 + MTTR)；1oo2 冗余把独立项降到 (λDU·T)²/3、
 *      2oo3 降到 (λDU·T)²；共因项恒为 β·λDU·(T/2+MTTR)，**与冗余度无关**。
 *      这就是"加了冗余却评不上更高 SIL"的算术原因：β 项不随通道数下降。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : λDU（每小时）、证明测试间隔 h、MTTR h、β（0~0.2）、冗余方案码 1/2/3
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLambdaDuPerH    : REAL                       ｜ 未检出危险失效率 /h
// [IN  ] fProofIntervalH  : REAL                       ｜ 证明测试间隔 h
// [IN  ] fMtthH           : REAL                       ｜ 平均修复时间 h
// [IN  ] fBetaFactor      : REAL                       ｜ 共因 β 因子 0~0.2
// [IN  ] iVotingCode      : INT                        ｜ 1=1oo1 2=1oo2 3=2oo3
// [OUT ] fPfdAvg          : REAL                       ｜ 平均失效概率
// [OUT ] iSilLevel        : INT                        ｜ 可达 SIL 等级 1~4
// [OUT ] fRrf             : REAL                       ｜ 风险降低因子 1/PFD
// [OUT ] fCcfShare        : REAL                       ｜ 共因项占 PFD 比例 0~1
// [OUT ] bBetaDominant    : BOOL                       ｜ 共因项占主导（>50%）
// [LOC ] nMt              : REAL                       ｜ 钳位后的 MTTR h
// [LOC ] nT               : REAL                       ｜ 单通道不可用度
// 计算口径 / formula: t=λ(T/2+M)；1oo1: P=t；1oo2: t²/3+λM；2oo3: t²+λM；总 P=独立+β·t
// 调用示例 / usage:
//   bOk := FC_DL_DiagSilPfdAvgCalc(fLambdaDuPerH := 2.0E-6, fProofIntervalH := 8760.0,
//           fMtthH := 8.0, fBetaFactor := 0.0, iVotingCode := 2, fPfdAvg => fP,
//           iSilLevel => iSil, fRrf => fR, fCcfShare => fS);
//   // 期望输出: fP=4.167e-05 iSil=4 fR=23996.5 fS=0.000
// 扫描周期 / scan:  证明测试/配置变更或每小时评估一次；纯函数带上一周期输入，可放 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagSilPfdAvgCalc : BOOL
VAR_INPUT
    fLambdaDuPerH    : REAL                      ;  // 未检出危险失效率 /h / Dangerous undetected rate
    fProofIntervalH  : REAL                      ;  // 证明测试间隔 h / Proof test interval
    fMtthH           : REAL                      ;  // 平均修复时间 h / Mean time to repair
    fBetaFactor      : REAL                      ;  // 共因 β 因子 0~0.2 / Common cause beta
    iVotingCode      : INT                       ;  // 1=1oo1 2=1oo2 3=2oo3 / Voting architecture
END_VAR
VAR_OUTPUT
    fPfdAvg          : REAL                      ;  // 平均失效概率 / PFDavg
    iSilLevel        : INT                       ;  // 可达 SIL 等级 1~4 / Achievable SIL
    fRrf             : REAL                      ;  // 风险降低因子 1/PFD / Risk reduction factor
    fCcfShare        : REAL                      ;  // 共因项占 PFD 比例 0~1 / CCF share of PFD
    bBetaDominant    : BOOL                      ;  // 共因项占主导（>50%） / CCF dominant
END_VAR
VAR
    nMt              : REAL                      ;  // 钳位后的 MTTR h / Clamped MTTR
    nT               : REAL                      ;  // 单通道不可用度 / Per-channel unavailability
END_VAR

IF (fLambdaDuPerH <= 0.0) OR (fProofIntervalH <= 0.0) THEN
    fPfdAvg := 1.0; iSilLevel := 0; fRrf := 1.0; fCcfShare := 0.0; bBetaDominant := FALSE;
    FC_DL_DiagSilPfdAvgCalc := FALSE;
    RETURN;
END_IF;

nMt := fMtthH;
IF nMt < 0.0 THEN nMt := 0.0; END_IF;

nT := fLambdaDuPerH * (fProofIntervalH / 2.0 + nMt);   // 单通道不可用度

CASE iVotingCode OF
    1: fPfdAvg := nT;                        // 单通道无共因失效，β 不参与
    2: fPfdAvg := nT * nT / 3.0 + fLambdaDuPerH * nMt + fBetaFactor * nT;
    3: fPfdAvg := nT * nT + fLambdaDuPerH * nMt + fBetaFactor * nT;
ELSE
    fPfdAvg := 1.0;
END_CASE;

IF fPfdAvg > 1.0 THEN fPfdAvg := 1.0; END_IF;
IF fPfdAvg <= 0.0 THEN fPfdAvg := 1.0e-12; END_IF;

fRrf := 1.0 / fPfdAvg;
IF iVotingCode >= 2 THEN
    fCcfShare := fBetaFactor * nT / fPfdAvg;
ELSE
    fCcfShare := 0.0;                        // 1oo1 不计共因
END_IF;
IF fCcfShare > 1.0 THEN fCcfShare := 1.0; END_IF;
bBetaDominant := fCcfShare > 0.5;

IF fPfdAvg < 1.0e-4 THEN
    iSilLevel := 4;
ELSIF fPfdAvg < 1.0e-3 THEN
    iSilLevel := 3;
ELSIF fPfdAvg < 1.0e-2 THEN
    iSilLevel := 2;
ELSE
    iSilLevel := 1;
END_IF;

FC_DL_DiagSilPfdAvgCalc := iSilLevel >= 2;

END_FUNCTION
