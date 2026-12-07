(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagRepairVerificationScore
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（修复验证）
 * 功能 (Function)       :
 *   修复有效性验证评分：修完不等于修好，工单不该在「师傅说好了」时关闭。
 *   三个可查的证据：① 观察时长是否够（至少跨过一个完整工艺周期）；
 *   ② 关键参数是否回到基线附近；③ 期间是否复发。
 *   三项加权成 0~100，并按「复发一票否决」给出结论，避免高分掩盖复发。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224 第 9 章（维修活动与
 *                         修复后功能验证的记录口径）、IEC 60300-3-1 维修性（验证与
 *                         关闭条件）、ISO 55001 资产管理（纠正措施有效性评价）；
 *                         评分模型为本件自定工程口径
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/INT 运算
 * 接口约定 (Contract)   : 观察时长与验证窗单位 [h]；rParamReturnPct 为「参数回到基线
 *                         的程度」0~100（100 = 完全回到基线）；
 *                         复发一票否决：nRecurrences > 0 直接判「未通过·复发」
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（权重合计 1.00）:
//   f_time = min(1, 观察时长 / 验证窗)     权重 0.40
//   f_par  = 参数回归度 / 100              权重 0.40
//   f_rec  = 1 - min(1, 复发次数 / 2)      权重 0.20
//   score  = 100 × Σ(权重 × 因子)
//   结论：复发 > 0 → 2（未通过·复发）；score >= 70 且观察时长已满 → 1（通过）；否则 0（证据不足）
// 调用示例 / usage:
//   nV := FC_DL_DiagRepairVerificationScore(tSinceRepairH := 36.0, tVerifyWindowH := 24.0,
//           rParamReturnPct := 92.0, nRecurrences := 0, rScore => rS,
//           nVerdict => nV, bCanClose => bClose);
// 扫描周期 / 10 min（工单关闭评审前的最后一次刷新）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagRepairVerificationScore : INT
VAR_INPUT
    tSinceRepairH   : REAL;   // 修复后已观察时长 [h]
    tVerifyWindowH  : REAL;   // 规定验证窗 [h]
    rParamReturnPct : REAL;   // 参数回归基线程度 [%]
    nRecurrences    : INT;    // 观察期内复发次数
END_VAR
VAR_OUTPUT
    rScore    : REAL;  // 验证评分 0~100
    nVerdict  : INT;   // 0 证据不足 ｜ 1 通过 ｜ 2 未通过·复发
    bCanClose : BOOL;  // TRUE = 可关闭工单
END_VAR
VAR CONSTANT
    DL_W1   : REAL := 0.40;
    DL_W2   : REAL := 0.40;
    DL_W3   : REAL := 0.20;
    DL_100  : REAL := 100.0;
    DL_PASS : REAL := 70.0;
    DL_EPS  : REAL := 0.0001;
END_VAR
VAR
    rF1, rF2, rF3 : REAL;
    rT : REAL;
END_VAR

// 段 1｜预置
rScore := 0.0;
nVerdict := 0;
bCanClose := FALSE;

// 段 2｜复发一票否决（先判，避免高分掩盖）
IF nRecurrences > 0 THEN
    // 仍算出分数供趋势参考，但结论固定为不通过
    rF3 := 1.0 - (INT_TO_REAL(nRecurrences) / 2.0);
    IF rF3 < 0.0 THEN
        rF3 := 0.0;
    END_IF;
    rF1 := 1.0;
    rF2 := LIMIT(0.0, rParamReturnPct / DL_100, 1.0);
    rScore := DL_100 * (DL_W1 * rF1 + DL_W2 * rF2 + DL_W3 * rF3);
    nVerdict := 2;
    bCanClose := FALSE;
ELSE
    // 段 3｜时长因子
    IF tVerifyWindowH > DL_EPS THEN
        rT := tSinceRepairH / tVerifyWindowH;
    ELSE
        rT := 0.0;
    END_IF;
    rF1 := LIMIT(0.0, rT, 1.0);

    // 段 4｜参数回归因子
    rF2 := LIMIT(0.0, rParamReturnPct / DL_100, 1.0);

    // 段 5｜无复发
    rF3 := 1.0;

    rScore := DL_100 * (DL_W1 * rF1 + DL_W2 * rF2 + DL_W3 * rF3);

    // 段 6｜结论：分数达标且观察时长已满才算通过
    IF (rScore >= DL_PASS) AND (rF1 >= 1.0) THEN
        nVerdict := 1;
        bCanClose := TRUE;
    ELSE
        nVerdict := 0;
        bCanClose := FALSE;
    END_IF;
END_IF;

FC_DL_DiagRepairVerificationScore := nVerdict;
END_FUNCTION
