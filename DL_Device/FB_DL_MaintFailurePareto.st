(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintFailurePareto
 * 类型 (Type)           : FB（故障模式计数与帕累托前 N）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 对一段故障事件流按故障码计数，输出出现次数最多的前 5 个
 *                         故障码及其占比，并给出「不同故障模式数」。维修会上最常见
 *                         的争论是「到底哪个是主因」，帕累托前 3 项通常已覆盖一半以上。
 *                         现场价值：把「感觉最近老是那个故障」换成有分母的排序。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224（故障模式与故障码
 *                         分类统计）与 Juran 帕累托分析原则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         选择排序法实现前 N（不使用倒序循环，兼容不支持 DOWNTO 的编译器）。
 * 接口约定 (Contract)   : 输入为「每次调用传入的最新一批故障码」还是「整段历史」由上层
 *                         决定；本件是无状态统计，不做跨周期累积（累积请用 FB_DL_AlarmAuditTrailRecord）。
 *                         故障码 0 视为无效码，跳过并计入 nInvalidCnt。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL ｜ 使能
// [IN   ] anCode    : ARRAY[0..15] OF INT ｜ 故障码序列（0 = 无效，跳过）
// [IN   ] nCount    : INT ｜ 有效条目数 0..16
// [OUT  ] anTopCode : ARRAY[0..4] OF INT ｜ 前 5 位故障码（不足补 0）
// [OUT  ] anTopCnt  : ARRAY[0..4] OF INT ｜ 对应次数
// [OUT  ] nTopN     : INT ｜ 实际输出的前 N 项个数
// [OUT  ] nDistinct : INT ｜ 不同故障模式数
// [OUT  ] rTopShare : REAL ｜ 前 5 项合计占比 0..1
// [OUT  ] nInvalidCnt : INT ｜ 无效码（0）个数
// 计算口径 / formula: 先按码归并计数，再选择排序取前 5；占比 = 前 5 计数和 / 有效总数
// 调用示例 / usage: fbPa(bEn := TRUE, anCode := anFaultCodes, nCount := nF);
//   FOR i := 0 TO fbPa.nTopN-1 DO 显示 fbPa.anTopCode[i] 与 fbPa.anTopCnt[i] END_FOR
// 扫描周期 / scan:    班次结算或维修分析时调用一次（无状态，可任意任务内调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintFailurePareto
VAR_INPUT
    bEn    : BOOL;
    anCode : ARRAY[0..15] OF INT;
    nCount : INT;
END_VAR
VAR_OUTPUT
    anTopCode   : ARRAY[0..4] OF INT;
    anTopCnt    : ARRAY[0..4] OF INT;
    nTopN       : INT;
    nDistinct   : INT;
    rTopShare   : REAL;
    nInvalidCnt : INT;
END_VAR
VAR
    anUc   : ARRAY[0..15] OF INT;
    anUcnt : ARRAY[0..15] OF INT;
    abUsed : ARRAY[0..15] OF BOOL;
    nU     : INT;
    i      : INT;
    j      : INT;
    nN     : INT;
    nValid : INT;
    nBest  : INT;
    nBestC : INT;
    nSum   : INT;
    r      : INT;
    bSeen  : BOOL;
END_VAR

nTopN := 0;
nDistinct := 0;
rTopShare := 0.0;
nInvalidCnt := 0;

FOR i := 0 TO 4 DO
    anTopCode[i] := 0;
    anTopCnt[i] := 0;
END_FOR;
FOR i := 0 TO 15 DO
    anUc[i] := 0;
    anUcnt[i] := 0;
    abUsed[i] := FALSE;
END_FOR;

IF NOT bEn THEN
    RETURN;
END_IF;

nN := nCount;
IF nN < 0 THEN
    nN := 0;
END_IF;
IF nN > 16 THEN
    nN := 16;
END_IF;

nU := 0;
nValid := 0;

i := 0;
WHILE i < nN DO
    IF anCode[i] = 0 THEN
        nInvalidCnt := nInvalidCnt + 1;
    ELSE
        nValid := nValid + 1;
        bSeen := FALSE;
        j := 0;
        WHILE j < nU DO
            IF anUc[j] = anCode[i] THEN
                anUcnt[j] := anUcnt[j] + 1;
                bSeen := TRUE;
            END_IF;
            j := j + 1;
        END_WHILE;
        IF NOT bSeen THEN
            IF nU < 16 THEN
                anUc[nU] := anCode[i];
                anUcnt[nU] := 1;
                nU := nU + 1;
            END_IF;
        END_IF;
    END_IF;
    i := i + 1;
END_WHILE;

nDistinct := nU;

(* 选择排序取前 5：每次在未选条目里取最大，不使用倒序循环 *)
r := 0;
WHILE (r < 5) AND (r < nU) DO
    nBest := -1;
    nBestC := -1;
    j := 0;
    WHILE j < nU DO
        IF (NOT abUsed[j]) AND (anUcnt[j] > nBestC) THEN
            nBest := j;
            nBestC := anUcnt[j];
        END_IF;
        j := j + 1;
    END_WHILE;
    IF nBest >= 0 THEN
        anTopCode[r] := anUc[nBest];
        anTopCnt[r] := anUcnt[nBest];
        abUsed[nBest] := TRUE;
        nTopN := nTopN + 1;
    END_IF;
    r := r + 1;
END_WHILE;

nSum := 0;
FOR i := 0 TO 4 DO
    nSum := nSum + anTopCnt[i];
END_FOR;

IF nValid > 0 THEN
    rTopShare := INT_TO_REAL(nSum) / INT_TO_REAL(nValid);
END_IF;

END_FUNCTION_BLOCK
