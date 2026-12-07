(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmInterlockConsistencyAudit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·定值一致性
 * 功能 (Function)       :
 *   报警定值与联锁定值的一致性核查：HI < HIHI < 联锁动作值，且各级留够死区与量程占比。
 *   这是报警合理化评审里最高频的缺陷类型：HIHI 设得比联锁动作值还高，
 *   结果联锁先动、HIHI 永远不报，操作员在联锁跳车后才知道越限。
 *   本件按顺序与间距双查：顺序错（>=）算硬缺陷，间距小于死区算软缺陷，
 *   两类分开计数，因为硬缺陷必须改定值，软缺陷可能只是死区设置问题。
 *   量程占比检查针对“定值贴着量程顶端”的情况：HI 设在 98% 量程时，
 *   正常波动就会常报警，这是无效报警的主要来源之一。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；ISA-18.2 第 8.2 节（定值设置与死区）、IEC 61511 第 10 章（SIS 定值）、GB/T 21109.1 第 10 章、EEMUA 191 第 7 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；量程或定值越界返回 FALSE；硬缺陷与软缺陷分别计数
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRangeHi      : REAL                     ｜ 仪表量程上限（工程量单位）
// [IN  ] fAlarmHi      : REAL                     ｜ HI 报警定值
// [IN  ] fAlarmHiHi    : REAL                     ｜ HIHI 报警定值
// [IN  ] fTrip         : REAL                     ｜ 联锁动作定值
// [IN  ] fDeadband     : REAL                     ｜ 死区（工程量单位）
// [OUT ] nHardDefect   : INT                      ｜ 顺序类硬缺陷数 0..2
// [OUT ] nSoftDefect   : INT                      ｜ 间距/量程类软缺陷数 0..2
// [OUT ] fGapHiHiToTrip : REAL                     ｜ HIHI 到联锁的间距
// [OUT ] bConsistent   : BOOL                     ｜ 无任何缺陷
// 计算口径 / formula: 顺序: HI<HIHI<trip；间距: (trip−HIHI)≥deadband；量程: HIHI ≤ 0.95×range
// 调用示例 / usage:
//   bOk := FC_DL_AlarmInterlockConsistencyAudit(fRangeHi := 100.0, fAlarmHi := 80.0,
//            fAlarmHiHi := 92.0, fTrip := 95.0, fDeadband := 2.0,
//            nHardDefect => nH, nSoftDefect => nS, fGapHiHiToTrip => fGap,
//            bConsistent => bC);
//   // 80 < 92 < 95 顺序正确（硬缺陷 0）；间距 3.0 ≥ 死区 2.0 合格；
//   // 92 ≤ 95 合格 → 无缺陷。若 HIHI 设 96：顺序错（硬缺陷 1）且联锁先动
// 扫描周期 / scan:  定值变更或每班评审时调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmInterlockConsistencyAudit : BOOL
VAR_INPUT
    fRangeHi       : REAL;
    fAlarmHi       : REAL;
    fAlarmHiHi     : REAL;
    fTrip          : REAL;
    fDeadband      : REAL;
END_VAR
VAR_OUTPUT
    nHardDefect    : INT;
    nSoftDefect    : INT;
    fGapHiHiToTrip : REAL;
    bConsistent    : BOOL;
END_VAR
VAR
    nH             : INT;
    nS             : INT;
    fGap           : REAL;
END_VAR
FC_DL_AlarmInterlockConsistencyAudit := FALSE;
nHardDefect := 0; nSoftDefect := 0; fGapHiHiToTrip := 0.0; bConsistent := FALSE;

// 段 1｜输入域
IF fRangeHi <= 0.0 THEN
    RETURN;
END_IF;
IF (fAlarmHi < 0.0) OR (fAlarmHiHi < 0.0) OR (fTrip < 0.0) THEN
    RETURN;
END_IF;
IF (fAlarmHi > fRangeHi * 1.2) OR (fTrip > fRangeHi * 1.2) THEN
    RETURN;
END_IF;
IF fDeadband < 0.0 THEN
    RETURN;
END_IF;

// 段 2｜顺序检查（硬缺陷：必须改定值）
nH := 0;
IF fAlarmHi >= fAlarmHiHi THEN
    nH := nH + 1;
END_IF;
IF fAlarmHiHi >= fTrip THEN
    nH := nH + 1;
END_IF;
nHardDefect := nH;

// 段 3｜间距与量程占比（软缺陷）
fGap := fTrip - fAlarmHiHi;
fGapHiHiToTrip := fGap;
nS := 0;
IF fGap < fDeadband THEN
    nS := nS + 1;
END_IF;
IF fAlarmHiHi > (0.95 * fRangeHi) THEN
    nS := nS + 1;
END_IF;
nSoftDefect := nS;

// 段 4｜总判定
IF (nH = 0) AND (nS = 0) THEN
    bConsistent := TRUE;
END_IF;
FC_DL_AlarmInterlockConsistencyAudit := TRUE;
END_FUNCTION
