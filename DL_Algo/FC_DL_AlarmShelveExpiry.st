(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmShelveExpiry
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·搁置与抑制
 * 功能 (Function)       :
 *   报警搁置（shelve）到期判定：搁置期内不推送、不录音，到期自动恢复推送。
 *      为什么必须硬性上限：无限期搁置等于永久屏蔽，现场会成为"消音黑箱"；
 *      本件对超过 fMaxShelveS 的设定直接判非法，不做静默截断。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 第 9.4 节搁置（shelving）、EEMUA 191 第 8 章、IEC 62682
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入搁置起始时刻、当前时刻、搁置时长与最长允许，输出剩余时间与到期/非法标志
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fShelveStartS  : REAL     ｜ 搁置起始 s
// [IN  ] fNowS          : REAL     ｜ 当前时刻 s
// [IN  ] fShelveDurS    : REAL     ｜ 搁置时长 s
// [IN  ] fMaxShelveS    : REAL     ｜ 最长允许 s
// [OUT ] fRemainS       : REAL     ｜ 剩余时间 s
// [OUT ] bShelved       : BOOL     ｜ 仍在搁置
// [OUT ] bExpired       : BOOL     ｜ 已到期
// [OUT ] bIllegal       : BOOL     ｜ 设定非法
// [OUT ] bOk            : BOOL     ｜ 输入有效
// [LOC ] fElapsedS      : REAL     ｜ 已过时间 s
// 计算口径 / formula:
//   remain = dur − (now − start)；搁置 = remain > 0；到期 = remain ≤ 0
// 调用示例 / usage:
//   bV := FC_DL_AlarmShelveExpiry(fShelveStartS := 1000.0, fNowS := 1600.0, fShelveDurS := 900.0,
//                 fMaxShelveS := 28800.0, fRemainS => 300.0, bShelved => TRUE,
//                 bExpired => FALSE, bIllegal => FALSE, bOk => TRUE);
//         // 已搁置 600 s / 设定 900 s：剩 300 s，未到期：fRemainS=300.0；bShelved=TRUE；bExpired=FALSE；bIllegal=FALSE；bOk=TRUE
// 扫描周期 / scan:  每 1 s 或报警推送前调用；时基回退（now < start）判非法，避免负时间掩盖到期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmShelveExpiry : BOOL
VAR_INPUT
    fShelveStartS  : REAL                    ;  // 搁置起始 s / Shelve start
    fNowS          : REAL                    ;  // 当前时刻 s / Now
    fShelveDurS    : REAL                    ;  // 搁置时长 s / Shelve duration
    fMaxShelveS    : REAL                    ;  // 最长允许 s / Max shelve
END_VAR
VAR_OUTPUT
    fRemainS       : REAL                    ;  // 剩余时间 s / Remaining
    bShelved       : BOOL                    ;  // 仍在搁置 / Shelved
    bExpired       : BOOL                    ;  // 已到期 / Expired
    bIllegal       : BOOL                    ;  // 设定非法 / Illegal setting
    bOk            : BOOL                    ;  // 输入有效 / Inputs valid
END_VAR
VAR
    fElapsedS      : REAL                    ;  // 已过时间 s / Elapsed
END_VAR
VAR CONSTANT
    DL_B5_SHELVE_MIN_S        : REAL     := 60.0             ;  // 最短搁置 s / Min shelve
    DL_B5_SHELVE_MAX_S        : REAL     := 28800.0          ;  // 最长搁置 s（8 h） / Max shelve
END_VAR
(* 段 0：出口预置 *)
FC_DL_AlarmShelveExpiry := FALSE;
fRemainS := 0.0; bShelved := FALSE; bExpired := FALSE; bIllegal := FALSE; bOk := FALSE;

(* 段 1：域闸（时长越界/时基回退一律判非法，不静默截断） *)
IF (fMaxShelveS < DL_B5_SHELVE_MIN_S) OR (fMaxShelveS > DL_B5_SHELVE_MAX_S) THEN
    bIllegal := TRUE; RETURN;
END_IF;
IF (fShelveDurS < DL_B5_SHELVE_MIN_S) OR (fShelveDurS > fMaxShelveS) THEN
    bIllegal := TRUE; RETURN;
END_IF;
IF (fShelveStartS < 0.0) OR (fNowS < fShelveStartS) THEN
    bIllegal := TRUE; RETURN;
END_IF;

(* 段 2：剩余时间与到期判定 *)
fElapsedS := fNowS - fShelveStartS;
fRemainS := fShelveDurS - fElapsedS;
bShelved := fRemainS > 0.0;
bExpired := NOT bShelved;
bOk := TRUE;

FC_DL_AlarmShelveExpiry := bExpired;
END_FUNCTION
