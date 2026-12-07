(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintAvailabilityCalc
 * 类型 (Type)           : FB（可用率与年停机小时换算）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 由 MTBF 与 MTTR 算稳态可用率，并换算成「每年停机小时」这一
 *                         生产端能直接感知的口径，同时按半导体/流程行业常用的分档
 *                         给出等级。可用率 99% 听起来不错，但折算到 8760 小时就是
 *                         87 小时停机，管理层往往到这一步才意识到差距。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60050-191（可用率定义
 *                         A = MTBF/(MTBF+MTTR)，稳态固有可用率）与 SEMI E10
 *                         （设备可靠性/可用率/可维护性指标口径）独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数。
 * 接口约定 (Contract)   : MTBF 或 MTTR 非正、或两者同时为 0 时 bInvalid=TRUE 且输出 -1；
 *                         nClass 0 待改进(<95%) / 1 一般(95~99%) / 2 良好(99~99.9%)
 *                         / 3 优秀(≥99.9%)。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn       : BOOL ｜ 使能
// [IN   ] rMtbf     : REAL ｜ 平均无故障时间（小时）
// [IN   ] rMttr     : REAL ｜ 平均修复时间（小时，含等待与诊断）
// [IN   ] rHoursYear: REAL ｜ 年日历小时（默认 8760，可改为计划运行小时）
// [OUT  ] rAvailability : REAL ｜ 稳态可用率 0..1（非法为 -1）
// [OUT  ] rDownHoursYr  : REAL ｜ 年停机小时
// [OUT  ] nClass        : INT ｜ 0 待改进 / 1 一般 / 2 良好 / 3 优秀
// [OUT  ] bInvalid      : BOOL ｜ 入参非法
// [OUT  ] bMttrDominant : BOOL ｜ 修复时间已超过无故障时间的一半（修比坏更费时）
// 计算口径 / formula: A = MTBF/(MTBF+MTTR)；年停机 = (1−A)×年小时
// 调用示例 / usage: fbAv(bEn := TRUE, rMtbf := 1200.0, rMttr := 8.0, rHoursYear := 8760.0);
//   IF fbAv.nClass <= 1 THEN 列入可靠性改进专项 END_IF
// 扫描周期 / scan:    班次结算或配置变更时调用；无积分环节
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintAvailabilityCalc
VAR_INPUT
    bEn        : BOOL;
    rMtbf      : REAL;
    rMttr      : REAL;
    rHoursYear : REAL;
END_VAR
VAR_OUTPUT
    rAvailability : REAL;
    rDownHoursYr  : REAL;
    nClass        : INT;
    bInvalid      : BOOL;
    bMttrDominant : BOOL;
END_VAR
VAR
    rHy : REAL;
    rA  : REAL;
END_VAR

rAvailability := -1.0;
rDownHoursYr := 0.0;
nClass := 0;
bInvalid := FALSE;
bMttrDominant := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF (rMtbf <= 0.0) OR (rMttr < 0.0) THEN
    bInvalid := TRUE;
    RETURN;
END_IF;

rHy := rHoursYear;
IF rHy <= 0.0 THEN
    rHy := 8760.0;
END_IF;

rA := rMtbf / (rMtbf + rMttr);
IF rA > 1.0 THEN
    rA := 1.0;
END_IF;

rAvailability := rA;
rDownHoursYr := (1.0 - rA) * rHy;

IF rMttr > (rMtbf * 0.5) THEN
    bMttrDominant := TRUE;                     (* 修复侧是主要损失，优先备件与诊断 *)
END_IF;

IF rA >= 0.999 THEN
    nClass := 3;
ELSIF rA >= 0.990 THEN
    nClass := 2;
ELSIF rA >= 0.950 THEN
    nClass := 1;
ELSE
    nClass := 0;
END_IF;

END_FUNCTION_BLOCK
