(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintWindowCapacityFit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·报警治理
 * 功能 (Function)       :
 *   维护窗口产能匹配：期望可完成工单数与"保守（P90 工时）"可完成数：
 *      可用工时 =（窗口 − 开工准备）× 班组数；期望数 = ⌊可用/平均工时⌋；
 *      保守数用 P90 单工时（μ+1.28σ）计算。两个数一起给，是为了让排程者看到
 *      "按平均排能排 10 单、按 P90 只剩 7 单"的落差——只报期望值必然超排、窗口末段留尾巴。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 窗口 h、平均单工时 h、工时标准差 h、班组数、开工准备 h
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fWindowH         : REAL                       ｜ 可用窗口 h
// [IN  ] fMeanJobH        : REAL                       ｜ 平均单工时 h
// [IN  ] fStdJobH         : REAL                       ｜ 单工时标准差 h
// [IN  ] nCrews           : INT                        ｜ 并行班组数
// [IN  ] fSetupH          : REAL                       ｜ 开工准备 h
// [OUT ] fAvailHours      : REAL                       ｜ 可用工时 h
// [OUT ] nExpected        : INT                        ｜ 期望可完成工单数
// [OUT ] nConservative    : INT                        ｜ P90 保守可完成数
// [OUT ] fUtilizationPct  : REAL                       ｜ 工时利用率 %
// [OUT ] bOverload        : BOOL                       ｜ 超排（期望>保守且利用率>95%）
// [LOC ] nCons            : REAL                       ｜ 保守数（实数）
// 计算口径 / formula: A=(W−S)·N；Nexp=⌊A/μ⌋；Ncons=⌊A/(μ+1.28σ)⌋；util=μ·Nexp/A
// 调用示例 / usage:
//   bOk := FC_DL_MaintWindowCapacityFit(fWindowH := 8.0, fMeanJobH := 1.5,
//           fStdJobH := 0.5, nCrews := 2, fSetupH := 0.5, fAvailHours => fA,
//           nExpected => nE, nConservative => nC, fUtilizationPct => fU);
//   // 期望输出: fA=15.0 nE=10 nC=7 fU=100.0
// 扫描周期 / scan:  随报警事件或每班一次；纯函数，输入上一周期递推量，可放 500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintWindowCapacityFit : BOOL
VAR_INPUT
    fWindowH         : REAL                      ;  // 可用窗口 h / Window length
    fMeanJobH        : REAL                      ;  // 平均单工时 h / Mean job duration
    fStdJobH         : REAL                      ;  // 单工时标准差 h / Job duration std
    nCrews           : INT                       ;  // 并行班组数 / Crew count
    fSetupH          : REAL                      ;  // 开工准备 h / Setup time
END_VAR
VAR_OUTPUT
    fAvailHours      : REAL                      ;  // 可用工时 h / Available hours
    nExpected        : INT                       ;  // 期望可完成工单数 / Expected jobs
    nConservative    : INT                       ;  // P90 保守可完成数 / Conservative jobs
    fUtilizationPct  : REAL                      ;  // 工时利用率 % / Utilisation
    bOverload        : BOOL                      ;  // 超排（期望>保守且利用率>95%） / Over-scheduled
END_VAR
VAR
    nCons            : REAL                      ;  // 保守数（实数） / Conservative count raw
END_VAR

IF (fWindowH <= fSetupH) OR (fMeanJobH <= 0.0) OR (nCrews <= 0) THEN
    fAvailHours := 0.0; nExpected := 0; nConservative := 0;
    fUtilizationPct := 0.0; bOverload := TRUE;
    FC_DL_MaintWindowCapacityFit := FALSE;
    RETURN;
END_IF;

fAvailHours := (fWindowH - fSetupH) * INT_TO_REAL(nCrews);

nExpected := REAL_TO_INT(fAvailHours / fMeanJobH);

nCons := fAvailHours / (fMeanJobH + 1.28 * ABS(fStdJobH));
IF nCons < 0.0 THEN nCons := 0.0; END_IF;
nConservative := REAL_TO_INT(nCons);

IF fAvailHours > 0.0 THEN
    fUtilizationPct := INT_TO_REAL(nExpected) * fMeanJobH / fAvailHours * 100.0;
ELSE
    fUtilizationPct := 0.0;
END_IF;

bOverload := (nExpected > nConservative) AND (fUtilizationPct > 95.0);

FC_DL_MaintWindowCapacityFit := bOverload = FALSE;

END_FUNCTION
