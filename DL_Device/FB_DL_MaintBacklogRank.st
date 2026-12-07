(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintBacklogRank
 * 类型 (Type)           : FB（维保积压排序：风险 × 超期紧急度）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 维保积压清单常有几十条，现场按「谁喊得响」排序，结果高风险
 *                         低噪设备一直被压着。本件按「风险等级 × (1 + 超期天数/30)」
 *                         打分排序，给出首选工单，并剔除「等待备件/等待停机窗口」
 *                         等被阻塞条目（被阻塞不等于不紧急，另行统计以便暴露瓶颈）。
 *                         现场价值：让排产会上的排序可复算，且能明确说出「卡在备件」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224（维护活动优先级）与
 *                         EN 13306（维护管理术语：积压与优先级）关于按风险与时限
 *                         排序的原则独立实现；评分权重为工程经验值，已注明。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数。
 * 接口约定 (Contract)   : 数组长度固定 8，nCount 限定 0..8；同分时取下标小者（先建单先做）。
 *                         bBlocked 条目不计入候选，但计入 nBlockedCount。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] nCount       : INT ｜ 有效条目数 0..8
// [IN   ] anRisk       : ARRAY[0..7] OF INT ｜ 风险等级 1..5（1 最低）
// [IN   ] arOverdueDay : ARRAY[0..7] OF REAL ｜ 已超期天数（负数=未到期）
// [IN   ] abBlocked    : ARRAY[0..7] OF BOOL ｜ 被阻塞（等备件/等窗口）
// [OUT  ] nBestIdx     : INT ｜ 首选条目下标（无可选为 -1）
// [OUT  ] rBestScore   : REAL ｜ 首选得分
// [OUT  ] nEligible    : INT ｜ 可选条目数
// [OUT  ] nBlockedCount: INT ｜ 被阻塞条目数
// [OUT  ] nOverdueCnt  : INT ｜ 已超期条目数（含被阻塞）
// 计算口径 / formula: score = risk × (1 + max(0, overdue)/30)；阻塞项排除
// 调用示例 / usage: fbBk(bEn := TRUE, nCount := nN, anRisk := anR, arOverdueDay := arD,
//   abBlocked := abB);
//   IF fbBk.nBestIdx >= 0 THEN 派工 anR[fbBk.nBestIdx] 级风险的第 nBestIdx 单 END_IF
// 扫描周期 / scan:    排产前调用一次；无状态积分，可在任意任务调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintBacklogRank
VAR_INPUT
    bEn          : BOOL;
    nCount       : INT;
    anRisk       : ARRAY[0..7] OF INT;
    arOverdueDay : ARRAY[0..7] OF REAL;
    abBlocked    : ARRAY[0..7] OF BOOL;
END_VAR
VAR_OUTPUT
    nBestIdx      : INT;
    rBestScore    : REAL;
    nEligible     : INT;
    nBlockedCount : INT;
    nOverdueCnt   : INT;
END_VAR
VAR
    i      : INT;
    nN     : INT;
    rS     : REAL;
    rOv    : REAL;
    nR     : INT;
END_VAR

nBestIdx := -1;
rBestScore := 0.0;
nEligible := 0;
nBlockedCount := 0;
nOverdueCnt := 0;

IF NOT bEn THEN
    RETURN;
END_IF;

nN := nCount;
IF nN < 0 THEN
    nN := 0;
END_IF;
IF nN > 8 THEN
    nN := 8;
END_IF;

i := 0;
WHILE i < nN DO
    rOv := arOverdueDay[i];
    IF rOv > 0.0 THEN
        nOverdueCnt := nOverdueCnt + 1;
    END_IF;

    IF abBlocked[i] THEN
        nBlockedCount := nBlockedCount + 1;
    ELSE
        nR := anRisk[i];
        IF nR < 1 THEN
            nR := 1;
        END_IF;
        IF nR > 5 THEN
            nR := 5;
        END_IF;

        IF rOv < 0.0 THEN
            rOv := 0.0;
        END_IF;

        rS := INT_TO_REAL(nR) * (1.0 + rOv / 30.0);
        nEligible := nEligible + 1;

        IF (nBestIdx < 0) OR (rS > rBestScore) THEN
            nBestIdx := i;
            rBestScore := rS;
        END_IF;
    END_IF;

    i := i + 1;
END_WHILE;

END_FUNCTION_BLOCK
