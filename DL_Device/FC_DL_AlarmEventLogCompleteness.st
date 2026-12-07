(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmEventLogCompleteness
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·记录完整性
 * 功能 (Function)       :
 *   报警→事件记录的完整性：每条报警（出现/确认/消失/旁路）都应有对应事件条目。
 *   本件按“应记条数 vs 实记条数”给完整率，并给出缺口条数与是否越线。
 *   为什么要把出现/确认/消失分开计：只比总数会互相抵消——漏 10 条出现、多 10 条确认，
 *   总数一样但记录已错。所以要求调用方把应记条数按动作分别累计好再传入。
 *   完整率 <99.5% 即判为记录链有缺口（审计追溯要求），不设可接受区间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；IEC 62682 第 12 章（报警记录与审计追溯）、21 CFR Part 11（电子记录）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 实记数大于应记数按 100% 处理并置 bOver；应记 0 返回 FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nShould       : INT                      ｜ 应记事件条数（>0）
// [IN  ] nActual       : INT                      ｜ 实记事件条数
// [IN  ] fLimitPct     : REAL                     ｜ 完整率下限 %（典型 99.5）
// [OUT ] fPct          : REAL                     ｜ 完整率 %（上限 100）
// [OUT ] nGap          : INT                      ｜ 缺口条数
// [OUT ] bGap          : BOOL                     ｜ 低于下限
// [OUT ] bOver         : BOOL                     ｜ 实记多于应记（重复写入）
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: pct = min(100, actual/should×100)；gap = max(0, should−actual)
// 调用示例 / usage:
//   bOk := FC_DL_AlarmEventLogCompleteness(nShould := 1240, nActual := 1232, fLimitPct := 99.5,
//            fPct => fP, nGap => nG, bGap => bG, bOver => bO, bOk => bV);
//   // 1232/1240 = 99.35% < 99.5% → 缺 8 条，判记录链有缺口
// 扫描周期 / scan:  每日一次批处理；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmEventLogCompleteness : BOOL
VAR_INPUT
    nShould        : INT;
    nActual        : INT;
    fLimitPct      : REAL;
END_VAR
VAR_OUTPUT
    fPct           : REAL;
    nGap           : INT;
    bGap           : BOOL;
    bOver          : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fTmp           : REAL;
END_VAR
bOk := FALSE; fPct := 0.0; nGap := 0; bGap := FALSE; bOver := FALSE;
IF (nShould < 1) OR (nActual < 0) OR (fLimitPct <= 0.0) OR (fLimitPct > 100.0) THEN
    FC_DL_AlarmEventLogCompleteness := FALSE;
    RETURN;
END_IF;

IF nActual >= nShould THEN
    fTmp := 100.0;
    nGap := 0;
    bOver := (nActual > nShould);
ELSE
    fTmp := INT_TO_REAL(nActual) * 100.0 / INT_TO_REAL(nShould);
    nGap := nShould - nActual;
END_IF;

fPct := fTmp;
bGap := (fPct < fLimitPct);
bOk := TRUE;
FC_DL_AlarmEventLogCompleteness := bOk;
END_FUNCTION
