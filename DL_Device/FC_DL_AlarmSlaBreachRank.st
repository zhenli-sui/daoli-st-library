(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmSlaBreachRank
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·报警治理
 * 功能 (Function)       :
 *   报警响应 SLA 违约度与排名分（按优先级加权、按重复次数放大）：
 *      违约比 = 实际确认时延 / SLA 时延；排名分 = 违约比 × 优先级权重 × (1+0.1·重复次数)。
 *      为什么重复次数要进分：同一条报警一天响 20 次且每次都超时，比一次偶发超时更该被治理，
 *      单纯按"违约比"排序会把噪声型顽固报警排到后面。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 确认时延 s、SLA s、优先级 1~4（1 最高）、同班重复次数
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fAckDelayS       : REAL                       ｜ 实际确认时延 s
// [IN  ] fSlaS            : REAL                       ｜ SLA 时延 s
// [IN  ] iPriority        : INT                        ｜ 优先级 1~4（1 最高）
// [IN  ] nRepeat          : INT                        ｜ 同班重复次数
// [OUT ] fBreachRatio     : REAL                       ｜ 违约比
// [OUT ] fRankScore       : REAL                       ｜ 排名分
// [OUT ] bBreached        : BOOL                       ｜ 已违约（ratio>1）
// [OUT ] bEscalate        : BOOL                       ｜ 升级治理（score≥4）
// [LOC ] nW               : INT                        ｜ 优先级权重
// [LOC ] nRep             : INT                        ｜ 钳位重复次数
// 计算口径 / formula: ratio=delay/SLA；score=ratio·w·(1+0.1·rep)；ratio>1 即违约；score≥4 升级治理
// 调用示例 / usage:
//   bEsc := FC_DL_AlarmSlaBreachRank(fAckDelayS := 45.0, fSlaS := 30.0, iPriority := 2,
//           nRepeat := 3, fBreachRatio => fR, fRankScore => fSc);
//   // 期望输出: fR=1.50 fSc=5.850 bEsc=True
// 扫描周期 / scan:  随报警事件或每班一次；纯函数，输入上一周期递推量，可放 500 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmSlaBreachRank : BOOL
VAR_INPUT
    fAckDelayS       : REAL                      ;  // 实际确认时延 s / Acknowledgement delay
    fSlaS            : REAL                      ;  // SLA 时延 s / SLA limit
    iPriority        : INT                       ;  // 优先级 1~4（1 最高） / Priority class
    nRepeat          : INT                       ;  // 同班重复次数 / Repeat count in shift
END_VAR
VAR_OUTPUT
    fBreachRatio     : REAL                      ;  // 违约比 / Breach ratio
    fRankScore       : REAL                      ;  // 排名分 / Rank score
    bBreached        : BOOL                      ;  // 已违约（ratio>1） / Breached
    bEscalate        : BOOL                      ;  // 升级治理（score≥4） / Escalate for rationalisation
END_VAR
VAR
    nW               : INT                       ;  // 优先级权重 / Priority weight
    nRep             : INT                       ;  // 钳位重复次数 / Clamped repeat
END_VAR

IF (fSlaS <= 0.0) OR (iPriority < 1) OR (iPriority > 4) THEN
    fBreachRatio := 0.0; fRankScore := 0.0; bBreached := FALSE; bEscalate := FALSE;
    FC_DL_AlarmSlaBreachRank := FALSE;
    RETURN;
END_IF;

nW := 5 - iPriority;            // 优先级 1 权重 4，优先级 4 权重 1
IF nW < 1 THEN nW := 1; END_IF;

fBreachRatio := fAckDelayS / fSlaS;

nRep := nRepeat;
IF nRep < 0 THEN nRep := 0; END_IF;

fRankScore := fBreachRatio * INT_TO_REAL(nW) * (1.0 + 0.1 * INT_TO_REAL(nRep));

bBreached := fBreachRatio > 1.0;
bEscalate := fRankScore >= 4.0;

FC_DL_AlarmSlaBreachRank := bEscalate;

END_FUNCTION
