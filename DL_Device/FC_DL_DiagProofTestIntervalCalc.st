(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagProofTestIntervalCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·功能安全
 * 功能 (Function)       :
 *   由目标 PFDavg 反算最大证明测试间隔（含证明测试覆盖率 PTC 折减）：
 *      有效未检出失效率 λ_eff=λDU·(1−PTC)：PTC=90% 意味着每次测试只"擦掉"90% 的潜在危险失效。
 *      1oo1: T=2·PFD/λ_eff；1oo2: T=sqrt(3·PFD)/λ_eff。
 *      很多项目把 PTC 当 100% 算，间隔直接放大 10 倍——这是 SIS 运行期最隐蔽的合规漏洞。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 目标 PFDavg、λDU /h、PTC 0~1、冗余方案码；输出最大间隔 h 与年检是否够
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTargetPfd       : REAL                       ｜ 目标 PFDavg
// [IN  ] fLambdaDuPerH    : REAL                       ｜ λDU /h
// [IN  ] fProofCoverage   : REAL                       ｜ 证明测试覆盖率 PTC 0~1
// [IN  ] iVotingCode      : INT                        ｜ 1=1oo1 2=1oo2
// [OUT ] fMaxIntervalH    : REAL                       ｜ 允许最大间隔 h
// [OUT ] fMaxIntervalMonths : REAL                       ｜ 折算月数
// [OUT ] fLambdaEff       : REAL                       ｜ 有效 λDU /h
// [OUT ] bAnnualEnough    : BOOL                       ｜ 年度测试是否满足
// [LOC ] nPtc             : REAL                       ｜ 钳位后的 PTC
// 计算口径 / formula: λeff=λ(1−PTC)；1oo1: T=2P/λeff；1oo2: T=sqrt(3P)/λeff
// 调用示例 / usage:
//   bOk := FC_DL_DiagProofTestIntervalCalc(fTargetPfd := 1.0E-3, fLambdaDuPerH := 2.0E-6,
//           fProofCoverage := 0.9, iVotingCode := 1, fMaxIntervalH => fT,
//           fMaxIntervalMonths => fM, fLambdaEff => fLe, bAnnualEnough => bA);
//   // 期望输出: fT=10000 fM=13.7 fLe=2.00e-07 bA=True
// 扫描周期 / scan:  证明测试/配置变更或每小时评估一次；纯函数带上一周期输入，可放 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagProofTestIntervalCalc : BOOL
VAR_INPUT
    fTargetPfd       : REAL                      ;  // 目标 PFDavg / Target PFDavg
    fLambdaDuPerH    : REAL                      ;  // λDU /h / Dangerous undetected rate
    fProofCoverage   : REAL                      ;  // 证明测试覆盖率 PTC 0~1 / Proof test coverage
    iVotingCode      : INT                       ;  // 1=1oo1 2=1oo2 / Voting architecture
END_VAR
VAR_OUTPUT
    fMaxIntervalH    : REAL                      ;  // 允许最大间隔 h / Max interval
    fMaxIntervalMonths : REAL                      ;  // 折算月数 / Max interval in months
    fLambdaEff       : REAL                      ;  // 有效 λDU /h / Effective lambda
    bAnnualEnough    : BOOL                      ;  // 年度测试是否满足 / Annual test sufficient
END_VAR
VAR
    nPtc             : REAL                      ;  // 钳位后的 PTC / Clamped proof coverage
END_VAR

IF (fTargetPfd <= 0.0) OR (fLambdaDuPerH <= 0.0) THEN
    fMaxIntervalH := 0.0; fMaxIntervalMonths := 0.0; fLambdaEff := 0.0;
    bAnnualEnough := FALSE;
    FC_DL_DiagProofTestIntervalCalc := FALSE;
    RETURN;
END_IF;

nPtc := fProofCoverage;
IF nPtc < 0.0 THEN nPtc := 0.0; END_IF;
IF nPtc > 1.0 THEN nPtc := 1.0; END_IF;

fLambdaEff := fLambdaDuPerH * (1.0 - nPtc);
IF fLambdaEff <= 1.0e-12 THEN
    fMaxIntervalH := 1.0e6;                     // 覆盖率 100% 时不再由本项约束
ELSE
    CASE iVotingCode OF
        1: fMaxIntervalH := 2.0 * fTargetPfd / fLambdaEff;
        2: fMaxIntervalH := SQRT(3.0 * fTargetPfd) / fLambdaEff;
    ELSE
        fMaxIntervalH := 2.0 * fTargetPfd / fLambdaEff;
    END_CASE;
END_IF;

fMaxIntervalMonths := fMaxIntervalH / 730.0;      // 按 30.4 天/月取整到 730 h
bAnnualEnough := fMaxIntervalH >= 8760.0;

FC_DL_DiagProofTestIntervalCalc := bAnnualEnough;

END_FUNCTION
