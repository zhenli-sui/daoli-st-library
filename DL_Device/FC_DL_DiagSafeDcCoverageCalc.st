(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSafeDcCoverageCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·功能安全
 * 功能 (Function)       :
 *   诊断覆盖率双口径（危险侧 DC / 安全侧 DC）与误停车率：
 *      危险侧 DC=λDD/(λDD+λDU) 决定 SIL 能力；安全侧 DC=λSD/(λSD+λSU) 只影响可用性。
 *      把两侧合并成一个"综合 DC"是常见错误：它会把"安全侧诊断很强、危险侧很弱"的
 *      回路算成高 DC，从而高估 SIL；反过来误停车率 STR=(λSD+λSU)·8760 被完全隐藏。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61508-1/-2/-6（PFDavg、SFF、HFT 架构约束、β 因子共因失效）、GB/T 20438（等同采标）、IEC 61511-1 第 11 章（SIS 运行期证明测试）、ISA-TR84.00.02（SIL 验证计算）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : λDD、λDU、λSD、λSU（每小时）；输出两侧 DC % 与年误停车次数
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLambdaDd        : REAL                       ｜ 检出危险失效 /h
// [IN  ] fLambdaDu        : REAL                       ｜ 未检出危险失效 /h
// [IN  ] fLambdaSd        : REAL                       ｜ 检出安全失效 /h
// [IN  ] fLambdaSu        : REAL                       ｜ 未检出安全失效 /h
// [OUT ] fDcDangerousPct  : REAL                       ｜ 危险侧 DC %
// [OUT ] fDcSafePct       : REAL                       ｜ 安全侧 DC %
// [OUT ] fSpuriousPerYear : REAL                       ｜ 年误停车次数
// [OUT ] bDcLow           : BOOL                       ｜ 危险侧 DC<60%
// [OUT ] bSpuriousHigh    : BOOL                       ｜ 误停车>1 次/年
// 计算口径 / formula: DC_D=λDD/(λDD+λDU)；DC_S=λSD/(λSD+λSU)；STR=(λSD+λSU)·8760
// 调用示例 / usage:
//   bOk := FC_DL_DiagSafeDcCoverageCalc(fLambdaDd := 1.0E-6, fLambdaDu := 2.0E-6,
//           fLambdaSd := 1.0E-6, fLambdaSu := 0.5E-6, fDcDangerousPct => fDcd,
//           fDcSafePct => fDcs, fSpuriousPerYear => fStr);
//   // 期望输出: fDcd=33.33 fDcs=66.67 fStr=0.0131
// 扫描周期 / scan:  证明测试/配置变更或每小时评估一次；纯函数带上一周期输入，可放 1 s 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagSafeDcCoverageCalc : BOOL
VAR_INPUT
    fLambdaDd        : REAL                      ;  // 检出危险失效 /h / Dangerous detected
    fLambdaDu        : REAL                      ;  // 未检出危险失效 /h / Dangerous undetected
    fLambdaSd        : REAL                      ;  // 检出安全失效 /h / Safe detected
    fLambdaSu        : REAL                      ;  // 未检出安全失效 /h / Safe undetected
END_VAR
VAR_OUTPUT
    fDcDangerousPct  : REAL                      ;  // 危险侧 DC % / Dangerous-side DC
    fDcSafePct       : REAL                      ;  // 安全侧 DC % / Safe-side DC
    fSpuriousPerYear : REAL                      ;  // 年误停车次数 / Spurious trips per year
    bDcLow           : BOOL                      ;  // 危险侧 DC<60% / DC too low
    bSpuriousHigh    : BOOL                      ;  // 误停车>1 次/年 / Spurious trips too frequent
END_VAR

IF (fLambdaDd + fLambdaDu) <= 0.0 THEN
    fDcDangerousPct := 0.0; fDcSafePct := 0.0;
    fSpuriousPerYear := (fLambdaSd + fLambdaSu) * 8760.0;
    bDcLow := TRUE; bSpuriousHigh := fSpuriousPerYear > 1.0;
    FC_DL_DiagSafeDcCoverageCalc := FALSE;
    RETURN;
END_IF;

fDcDangerousPct := fLambdaDd / (fLambdaDd + fLambdaDu) * 100.0;

IF (fLambdaSd + fLambdaSu) > 0.0 THEN
    fDcSafePct := fLambdaSd / (fLambdaSd + fLambdaSu) * 100.0;
ELSE
    fDcSafePct := 0.0;
END_IF;

fSpuriousPerYear := (fLambdaSd + fLambdaSu) * 8760.0;
bDcLow := fDcDangerousPct < 60.0;
bSpuriousHigh := fSpuriousPerYear > 1.0;

FC_DL_DiagSafeDcCoverageCalc := (bDcLow = FALSE) AND (bSpuriousHigh = FALSE);

END_FUNCTION
