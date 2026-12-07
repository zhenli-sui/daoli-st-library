(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintDueFromRuntime
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·维护到期
 * 功能 (Function)       :
 *   维护到期双判据：运行小时 与 启停次数 各自折算消耗比，取大者为综合消耗；
 *      ≥100% 判到期，≥预警比判预警。为什么不能只看运行小时：
 *      高频启停设备的接触器/软启/抱闸按动作次数寿命先到，只算小时会漏维护。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60034-1 运行制、ISA-18.2 维护类报警约定、设备手册维护周期章节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入累计运行小时、上次维护时的小时数、启停次数与两项限值，输出两项消耗比、综合消耗与到期/预警
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRunHours      : REAL     ｜ 累计运行小时
// [IN  ] fLastMaintHours : REAL     ｜ 上次维护小时
// [IN  ] nStarts        : INT      ｜ 累计启停次数
// [IN  ] nStartLimit    : INT      ｜ 启停限值
// [IN  ] fHourLimit     : REAL     ｜ 小时限值
// [IN  ] fWarnRatio     : REAL     ｜ 预警比
// [OUT ] fHourRatio     : REAL     ｜ 小时消耗比
// [OUT ] fStartRatio    : REAL     ｜ 启停消耗比
// [OUT ] fUsedRatio     : REAL     ｜ 综合消耗比
// [OUT ] bDue           : BOOL     ｜ 到期
// [OUT ] bWarn          : BOOL     ｜ 预警
// [OUT ] bOk            : BOOL     ｜ 输入有效
// [LOC ] fHr            : REAL     ｜ 小时比中间量
// [LOC ] fSr            : REAL     ｜ 启停比中间量
// 计算口径 / formula:
//   小时比 = (run − last)/hourLimit；启停比 = starts/startLimit；综合 = max；到期 = 综合 ≥ 1
// 调用示例 / usage:
//   bV := FC_DL_MaintDueFromRuntime(fRunHours := 4200.0, fLastMaintHours := 0.0, nStarts := 900,
//                 nStartLimit := 1000, fHourLimit := 5000.0, fWarnRatio := 0.9,
//                 fHourRatio => 0.84, fStartRatio => 0.9, fUsedRatio => 0.9,
//                 bDue => FALSE, bWarn => TRUE, bOk => TRUE);
//         // 小时比 0.84、启停比 0.90：综合 0.90 触发预警但未到期：fHourRatio=0.84；fStartRatio=0.9；fUsedRatio=0.9；bDue=FALSE；bWarn=TRUE；bOk=TRUE
// 扫描周期 / scan:  每 1~10 s 调用一次（或每班一次）；累计小时由调用方以运行位积分得到
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MaintDueFromRuntime : BOOL
VAR_INPUT
    fRunHours      : REAL                    ;  // 累计运行小时 / Run hours
    fLastMaintHours: REAL                    ;  // 上次维护小时 / Hours at last maintenance
    nStarts        : INT                     ;  // 累计启停次数 / Start count
    nStartLimit    : INT                     ;  // 启停限值 / Start limit
    fHourLimit     : REAL                    ;  // 小时限值 / Hour limit
    fWarnRatio     : REAL                    ;  // 预警比 / Warn ratio
END_VAR
VAR_OUTPUT
    fHourRatio     : REAL                    ;  // 小时消耗比 / Hour ratio
    fStartRatio    : REAL                    ;  // 启停消耗比 / Start ratio
    fUsedRatio     : REAL                    ;  // 综合消耗比 / Used ratio
    bDue           : BOOL                    ;  // 到期 / Due
    bWarn          : BOOL                    ;  // 预警 / Warn
    bOk            : BOOL                    ;  // 输入有效 / Inputs valid
END_VAR
VAR
    fHr            : REAL                    ;  // 小时比中间量 / Hour scratch
    fSr            : REAL                    ;  // 启停比中间量 / Start scratch
END_VAR
VAR CONSTANT
    DL_B5_HOUR_MAX            : REAL     := 200000.0         ;  // 小时限值硬上限 h / Hour hard cap
    DL_B5_WARN_MIN            : REAL     := 0.5              ;  // 预警比下限 / Min warn ratio
    DL_B5_WARN_MAX            : REAL     := 0.99             ;  // 预警比上限 / Max warn ratio
END_VAR
(* 段 0：出口预置 *)
FC_DL_MaintDueFromRuntime := FALSE;
fHourRatio := 0.0; fStartRatio := 0.0; fUsedRatio := 0.0;
bDue := FALSE; bWarn := FALSE; bOk := FALSE;

(* 段 1：域闸（限值为 0 时禁止除法） *)
IF (fHourLimit <= 0.0) OR (fHourLimit > DL_B5_HOUR_MAX) THEN RETURN; END_IF;
IF nStartLimit <= 0 THEN RETURN; END_IF;
IF (fWarnRatio < DL_B5_WARN_MIN) OR (fWarnRatio > DL_B5_WARN_MAX) THEN RETURN; END_IF;
IF (fRunHours < 0.0) OR (fLastMaintHours < 0.0) OR (nStarts < 0) THEN RETURN; END_IF;
IF fLastMaintHours > fRunHours THEN RETURN; END_IF;  // 上次维护小时不得超前 / no future baseline

(* 段 2：两项消耗比 *)
fHr := (fRunHours - fLastMaintHours) / fHourLimit;
fSr := INT_TO_REAL(nStarts) / INT_TO_REAL(nStartLimit);
fHourRatio := fHr;
fStartRatio := fSr;

(* 段 3：综合取大，判到期/预警 *)
IF fHr >= fSr THEN
    fUsedRatio := fHr;
ELSE
    fUsedRatio := fSr;
END_IF;
bOk := TRUE;
bDue := fUsedRatio >= 1.0;
bWarn := (fUsedRatio >= fWarnRatio) AND (NOT bDue);

FC_DL_MaintDueFromRuntime := bDue;
END_FUNCTION
