(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmHysteresisReassert
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·回差与重复报警
 * 功能 (Function)       :
 *   报警回差（死区）与重报：值升到阈值才置位，跌到"阈值−回差"以下才复位，
 *      中间区间保持原状态；置位那一次打 bReasserted，供"重复报警计数"使用。
 *      为什么必须有回差：无回差时值在阈值上下来回 0.2% 就会每个扫描周期置/复位一次，
 *      报警日志被同一条刷满，真正的第二条报警被淹掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 第 7 节死区（deadband）、EEMUA 191 第 4 章、IEC 62682 报警条件定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入过程值、阈值、回差与上周期状态，输出本周期状态、是否重报、是否复位
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fValue         : REAL     ｜ 过程值
// [IN  ] fThreshold     : REAL     ｜ 报警阈值
// [IN  ] fDeadband      : REAL     ｜ 回差
// [IN  ] bActivePrev    : BOOL     ｜ 上周期状态
// [OUT ] bActive        : BOOL     ｜ 本周期状态
// [OUT ] bReasserted    : BOOL     ｜ 新置位（重报）
// [OUT ] bCleared       : BOOL     ｜ 复位
// [OUT ] bOk            : BOOL     ｜ 输入有效
// [LOC ] fResetLevel    : REAL     ｜ 复位门槛
// [LOC ] bNext          : BOOL     ｜ 状态中间量
// 计算口径 / formula:
//   value ≥ thr → 置位；value < thr−db → 复位；其间保持 prev；重报 = 置位且 prev=false
// 调用示例 / usage:
//   bV := FC_DL_AlarmHysteresisReassert(fValue := 52.4, fThreshold := 52.0, fDeadband := 1.0,
//                 bActivePrev := FALSE, bActive => TRUE, bReasserted => TRUE,
//                 bCleared => FALSE, bOk => TRUE);
//         // 52.4 ≥ 阈值 52.0 且上周期未报警：置位并记重报一次：bActive=TRUE；bReasserted=TRUE；bCleared=FALSE；bOk=TRUE
// 扫描周期 / scan:  每个采集任务周期调用（建议 100 ms 或与 AI 采样同步）；bActive 必须回写 bActivePrev
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmHysteresisReassert : BOOL
VAR_INPUT
    fValue         : REAL                    ;  // 过程值 / Process value
    fThreshold     : REAL                    ;  // 报警阈值 / Threshold
    fDeadband      : REAL                    ;  // 回差 / Deadband
    bActivePrev    : BOOL                    ;  // 上周期状态 / Previous state
END_VAR
VAR_OUTPUT
    bActive        : BOOL                    ;  // 本周期状态 / Active
    bReasserted    : BOOL                    ;  // 新置位（重报） / Re-asserted
    bCleared       : BOOL                    ;  // 复位 / Cleared
    bOk            : BOOL                    ;  // 输入有效 / Inputs valid
END_VAR
VAR
    fResetLevel    : REAL                    ;  // 复位门槛 / Reset level
    bNext          : BOOL                    ;  // 状态中间量 / State scratch
END_VAR
VAR CONSTANT
    DL_B5_VALUE_ABS_MAX       : REAL     := 1.0E9            ;  // 过程值绝对值上限 / Value cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_AlarmHysteresisReassert := FALSE;
bActive := bActivePrev; bReasserted := FALSE; bCleared := FALSE; bOk := FALSE;

(* 段 1：域闸（阈值必须为正，回差必须小于阈值） *)
IF (fThreshold <= 0.0) OR (fThreshold > DL_B5_VALUE_ABS_MAX) THEN RETURN; END_IF;
IF (fDeadband < 0.0) OR (fDeadband >= fThreshold) THEN RETURN; END_IF;
IF (fValue < -DL_B5_VALUE_ABS_MAX) OR (fValue > DL_B5_VALUE_ABS_MAX) THEN RETURN; END_IF;

(* 段 2：三区判定（上区置位 / 下区复位 / 中区保持） *)
fResetLevel := fThreshold - fDeadband;
IF fValue >= fThreshold THEN
    bNext := TRUE;
ELSIF fValue < fResetLevel THEN
    bNext := FALSE;
ELSE
    bNext := bActivePrev;
END_IF;

bActive := bNext;
bReasserted := bActive AND (NOT bActivePrev);
bCleared := (NOT bActive) AND bActivePrev;
bOk := TRUE;

FC_DL_AlarmHysteresisReassert := bActive;
END_FUNCTION
