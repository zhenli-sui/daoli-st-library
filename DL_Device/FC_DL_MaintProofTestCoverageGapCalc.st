(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintProofTestCoverageGapCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（定期试验覆盖缺口）
 * 功能 (Function)       :
 *   6 台安全仪表设备（或 SIF 回路）的「上次试验距今天数 vs 规定间隔」覆盖缺口扫描：
 *   给出逾期台数、最严重逾期倍率与最该先做的那一台。
 *   覆盖率是安全仪表系统最诚实的指标——设计再好，只要试验没做，PFD 就是按「没做」算的。
 *   排产时按「逾期倍率」而不是按「到期先后」排序，因为拖到 3 倍间隔的那台，
 *   其未检出危险失效的概率已经远超排在前面的几台。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61511-1 第 16.2 节（SIS 定期
 *                         功能测试与试验间隔）、IEC 61508-2 表 B.1（检验测试覆盖率 PTC
 *                         对 PFD 的影响）、ISO 14224 第 9 章（维修记录口径）；判据自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/INT 运算
 * 接口约定 (Contract)   : 两个数组同长（0..5），间隔单位为天；未使用槽位把间隔填 0 即可跳过；
 *                         逾期倍率 = 已过天数 / 规定间隔，>= 1.0 即逾期；
 *                         输出最严重项的索引（0..5），无逾期时回 -1
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   ratio_i = days_i / interval_i    （interval_i = 0 的槽位跳过）
//   overdue = Σ(ratio_i >= 1.0)
//   maxRatio = max(ratio_i)，worst = 对应索引
//   判据：maxRatio > 1.5 → 立即排产；1.0~1.5 → 本窗口必须完成
// 调用示例 / usage:
//   nN := FC_DL_MaintProofTestCoverageGapCalc(aDaysSince := aDays, aIntervalDays := aIv,
//           nOverdue => nOd, rMaxRatio => rMx, nWorstIdx => nW,
//           nAction => nAct, bAnyOverdue => bAny);
// 扫描周期 / 1 h（试验计划看板，小时级刷新）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintProofTestCoverageGapCalc : INT
VAR_INPUT
    aDaysSince    : ARRAY[0..5] OF REAL;  // 距上次试验天数
    aIntervalDays : ARRAY[0..5] OF REAL;  // 规定间隔天数（0 = 槽位不用）
END_VAR
VAR_OUTPUT
    nOverdue      : INT;    // 逾期台数
    rMaxRatio     : REAL;   // 最严重逾期倍率
    nWorstIdx     : INT;    // 最严重项索引，-1 = 无
    nAction       : INT;    // 0 无逾期 ｜ 1 本窗口完成 ｜ 2 立即排产
    bAnyOverdue   : BOOL;   // TRUE = 至少一台逾期
END_VAR
VAR CONSTANT
    DL_ONE   : REAL := 1.0;
    DL_URG   : REAL := 1.5;
    DL_EPS   : REAL := 0.0001;
END_VAR
VAR
    i    : INT;
    rR   : REAL;
END_VAR

// 段 1｜预置
nOverdue := 0;
rMaxRatio := 0.0;
nWorstIdx := -1;
nAction := 0;
bAnyOverdue := FALSE;

// 段 2｜逐台扫描
FOR i := 0 TO 5 DO
    IF aIntervalDays[i] > DL_EPS THEN
        rR := aDaysSince[i] / aIntervalDays[i];
        IF rR >= DL_ONE THEN
            nOverdue := nOverdue + 1;
            bAnyOverdue := TRUE;
        END_IF;
        // 最严重项按倍率排序（不是按到期先后），无逾期时也记录最高倍率
        IF (nWorstIdx < 0) OR (rR > rMaxRatio) THEN
            rMaxRatio := rR;
            IF rR >= DL_ONE THEN
                nWorstIdx := i;
            END_IF;
        END_IF;
    END_IF;
END_FOR;

// 段 3｜分级
IF rMaxRatio > DL_URG THEN
    nAction := 2;
ELSIF bAnyOverdue THEN
    nAction := 1;
ELSE
    nAction := 0;
END_IF;

FC_DL_MaintProofTestCoverageGapCalc := nOverdue;
END_FUNCTION
