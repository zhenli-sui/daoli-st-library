(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintMtbfCalc
 * 类型 (Type)           : FB（MTBF 计算与单侧置信下限）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 由「累计运行小时（剔除计划停机）」与「故障次数」算 MTBF，
 *                         并给出近似单侧 90% 置信下限与样本充分性判定。只报点估计
 *                         是常见的误导：3 次故障算出的 MTBF 与 30 次的可信度差很远。
 *                         现场价值：备件安全库存与保修谈判都用得上，且能明确说出
 *                         「现在样本还不够，别拿这个数对外承诺」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60050-191（可靠性术语：
 *                         MTBF 定义，运行时间不含计划停机）与 NIST/SEMATECH 手册
 *                         关于指数分布参数的近似置信区间原则独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数 + SQRT。
 * 接口约定 (Contract)   : nFailCount=0 时输出 rMtbf=-1 且 bNoFailure=TRUE（不能当作
 *                         无限可靠）；置信下限仅在 n≥3 时给出，否则 bLowerValid=FALSE。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能
// [IN   ] rRunHours   : REAL ｜ 累计运行小时（已剔除计划停机）
// [IN   ] nFailCount  : INT ｜ 统计窗口内故障次数
// [IN   ] rZ90        : REAL ｜ 单侧 90% 正态分位（默认 1.2816，可配）
// [OUT  ] rMtbf       : REAL ｜ 点估计（小时）；无故障时为 -1
// [OUT  ] rMtbfLower  : REAL ｜ 近似 90% 单侧置信下限（不适用为 -1）
// [OUT  ] bNoFailure  : BOOL ｜ 窗口内零故障
// [OUT  ] bLowerValid : BOOL ｜ 置信下限可用（n≥3 且运行小时>0）
// [OUT  ] bEnoughData : BOOL ｜ 样本充分（n≥5），可用于对外口径
// [OUT  ] bBadParam   : BOOL ｜ 入参非法（负运行小时或负故障数）
// 计算口径 / formula: MTBF = T/n；下限近似 = MTBF × (1 − z/√n)（n≥3，指数分布大样本近似）
// 调用示例 / usage: fbMt(bEn := TRUE, rRunHours := rTotH, nFailCount := nFails, rZ90 := 1.2816);
//   IF fbMt.bEnoughData THEN 用 rMtbfLower 做备件安全库存 END_IF
// 扫描周期 / scan:    1 s 级或事件驱动（每次故障结算后调用一次即可）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintMtbfCalc
VAR_INPUT
    bEn        : BOOL;
    rRunHours  : REAL;
    nFailCount : INT;
    rZ90       : REAL;
END_VAR
VAR_OUTPUT
    rMtbf       : REAL;
    rMtbfLower  : REAL;
    bNoFailure  : BOOL;
    bLowerValid : BOOL;
    bEnoughData : BOOL;
    bBadParam   : BOOL;
END_VAR
VAR
    rN   : REAL;
    rZ   : REAL;
    rF   : REAL;
END_VAR

rMtbf := -1.0;
rMtbfLower := -1.0;
bNoFailure := FALSE;
bLowerValid := FALSE;
bEnoughData := FALSE;
bBadParam := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF (rRunHours < 0.0) OR (nFailCount < 0) THEN
    bBadParam := TRUE;
    RETURN;
END_IF;

IF rRunHours <= 0.0 THEN
    bBadParam := TRUE;
    RETURN;
END_IF;

IF nFailCount = 0 THEN
    bNoFailure := TRUE;                        (* 零故障 ≠ 无限 MTBF *)
    RETURN;
END_IF;

rN := INT_TO_REAL(nFailCount);
rMtbf := rRunHours / rN;

IF nFailCount >= 3 THEN
    rZ := rZ90;
    IF rZ <= 0.0 THEN
        rZ := 1.2816;
    END_IF;
    rF := 1.0 - (rZ / SQRT(rN));
    IF rF < 0.05 THEN
        rF := 0.05;                            (* 小样本时下限不为负 *)
    END_IF;
    rMtbfLower := rMtbf * rF;
    bLowerValid := TRUE;
END_IF;

IF nFailCount >= 5 THEN
    bEnoughData := TRUE;
END_IF;

END_FUNCTION_BLOCK
