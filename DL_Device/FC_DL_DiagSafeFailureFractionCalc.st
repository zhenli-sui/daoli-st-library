(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSafeFailureFractionCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·功能安全
 * 功能 (Function)       :
 *   安全失效分数 SFF 与 HFT=0 下的 SIL 上限（IEC 61508-2 表 2/表 3）：
 *      SFF=(λS+λDD)/(λS+λDD+λDU)。注意分子含"安全失效"（λS），
 *      只把 λDD 放进分子会系统性低估 SFF 一个档，把本来能到 SIL3 的回路判成 SIL2。
 *      本件只给 HFT=0（单通道）的架构约束；HFT≥1 时上限另行放宽，由调用方按表查。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : λS、λDD、λDU（每小时）；输出 SFF % 与 HFT=0 下最大 SIL
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLambdaS         : REAL                       ｜ 安全失效率 /h
// [IN  ] fLambdaDd        : REAL                       ｜ 检出危险失效率 /h
// [IN  ] fLambdaDu        : REAL                       ｜ 未检出危险失效率 /h
// [OUT ] fSffPct          : REAL                       ｜ 安全失效分数 %
// [OUT ] fTotalLambda     : REAL                       ｜ 总失效率 /h
// [OUT ] iMaxSilHft0      : INT                        ｜ HFT=0 下最大 SIL
// [OUT ] bSffLow          : BOOL                       ｜ SFF<60（限 SIL1，需改架构）
// [LOC ] nSum             : REAL                       ｜ 总失效率中间量 /h
// 计算口径 / formula: SFF=(λS+λDD)/Σλ；SFF<60→SIL1，60~90→SIL2，90~99→SIL3，≥99→SIL4
// 调用示例 / usage:
//   bOk := FC_DL_DiagSafeFailureFractionCalc(fLambdaS := 3.0E-6, fLambdaDd := 1.0E-6,
//           fLambdaDu := 2.0E-6, fSffPct => fS, fTotalLambda => fTot, iMaxSilHft0 => iSil);
//   // 期望输出: fS=66.67 fTot=6.00e-06 iSil=2
// 扫描周期 / scan:  证明测试/配置变更或每小时评估一次；纯函数带上一周期输入，可放 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagSafeFailureFractionCalc : BOOL
VAR_INPUT
    fLambdaS         : REAL                      ;  // 安全失效率 /h / Safe failure rate
    fLambdaDd        : REAL                      ;  // 检出危险失效率 /h / Dangerous detected rate
    fLambdaDu        : REAL                      ;  // 未检出危险失效率 /h / Dangerous undetected rate
END_VAR
VAR_OUTPUT
    fSffPct          : REAL                      ;  // 安全失效分数 % / Safe failure fraction
    fTotalLambda     : REAL                      ;  // 总失效率 /h / Total failure rate
    iMaxSilHft0      : INT                       ;  // HFT=0 下最大 SIL / Max SIL at HFT=0
    bSffLow          : BOOL                      ;  // SFF<60（限 SIL1，需改架构） / SFF below 60
END_VAR
VAR
    nSum             : REAL                      ;  // 总失效率中间量 /h / Sum of rates
END_VAR

nSum := fLambdaS + fLambdaDd + fLambdaDu;
IF nSum <= 0.0 THEN
    fSffPct := 0.0; fTotalLambda := 0.0; iMaxSilHft0 := 0; bSffLow := TRUE;
    FC_DL_DiagSafeFailureFractionCalc := FALSE;
    RETURN;
END_IF;

IF (fLambdaS < 0.0) OR (fLambdaDd < 0.0) OR (fLambdaDu < 0.0) THEN
    fSffPct := 0.0; fTotalLambda := nSum; iMaxSilHft0 := 0; bSffLow := TRUE;
    FC_DL_DiagSafeFailureFractionCalc := FALSE;
    RETURN;
END_IF;

fTotalLambda := nSum;
fSffPct := (fLambdaS + fLambdaDd) / nSum * 100.0;

IF fSffPct >= 99.0 THEN
    iMaxSilHft0 := 4;
ELSIF fSffPct >= 90.0 THEN
    iMaxSilHft0 := 3;
ELSIF fSffPct >= 60.0 THEN
    iMaxSilHft0 := 2;
ELSE
    iMaxSilHft0 := 1;
END_IF;

bSffLow := fSffPct < 60.0;

FC_DL_DiagSafeFailureFractionCalc := iMaxSilHft0 >= 2;

END_FUNCTION
