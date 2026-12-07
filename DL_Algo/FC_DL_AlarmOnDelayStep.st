(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmOnDelayStep
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·延时确认
 * 功能 (Function)       :
 *   报警 ON 延时确认的步进器（不依赖 TON 实例，便于在任意任务周期复用）：
 *      原始位持续 fDelayS 秒才确认；未达延时就消失的脉冲判为瞬扰并置 bRejectShort。
 *      为什么不用 ≥ 一个 TON：一个 TON 实例只能绑一条报警，500 点报警就要 500 个实例；
 *      本件把"计时器状态"外置为 fElapsedS，一个数组配一次调用即可批量处理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 第 7 节报警死区与延时、EEMUA 191 第 4 章瞬扰过滤、IEC 61131-3 第 2 版 TON 语义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入原始位、上周期已计时、延时设定与本周期间隔，输出本周期的确认位与新计时值
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bRaw           : BOOL     ｜ 原始报警位
// [IN  ] fElapsedS      : REAL     ｜ 已累计时间 s
// [IN  ] fDelayS        : REAL     ｜ 延时设定 s
// [IN  ] fDtS           : REAL     ｜ 任务周期 s
// [OUT ] bConfirmed     : BOOL     ｜ 延时确认
// [OUT ] fElapsedNew    : REAL     ｜ 新累计时间 s
// [OUT ] bRejectShort   : BOOL     ｜ 判为瞬扰
// [LOC ] fNext          : REAL     ｜ 计时中间量
// 计算口径 / formula:
//   bRaw: t'=min(t+dt, delay)，确认 = (t' ≥ delay)；¬bRaw: t'=0，瞬扰 = (0 < t < delay)
// 调用示例 / usage:
//   bV := FC_DL_AlarmOnDelayStep(bRaw := TRUE, fElapsedS := 12.0, fDelayS := 15.0,
//                 fDtS := 0.5, bConfirmed => FALSE, fElapsedNew => 12.5,
//                 bRejectShort => FALSE);
//         // 累计 12.5 s 未达 15 s：未确认、继续计时：bConfirmed=FALSE；fElapsedNew=12.5；bRejectShort=FALSE
// 扫描周期 / scan:  每个报警任务周期调用一次（建议 50~200 ms）；fElapsedS 必须由调用方回写，纯函数本身不保持状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmOnDelayStep : BOOL
VAR_INPUT
    bRaw           : BOOL                    ;  // 原始报警位 / Raw alarm
    fElapsedS      : REAL                    ;  // 已累计时间 s / Accumulated seconds
    fDelayS        : REAL                    ;  // 延时设定 s / On-delay seconds
    fDtS           : REAL                    ;  // 任务周期 s / Task interval
END_VAR
VAR_OUTPUT
    bConfirmed     : BOOL                    ;  // 延时确认 / Confirmed
    fElapsedNew    : REAL                    ;  // 新累计时间 s / New accumulated seconds
    bRejectShort   : BOOL                    ;  // 判为瞬扰 / Short pulse rejected
END_VAR
VAR
    fNext          : REAL                    ;  // 计时中间量 / Timer scratch
END_VAR
VAR CONSTANT
    DL_B5_DT_MAX_S            : REAL     := 5.0              ;  // 允许的最大任务周期 s / Max task interval
    DL_B5_DELAY_MAX_S         : REAL     := 3600.0           ;  // 允许的最大延时 s / Max on-delay
END_VAR
(* 段 0：出口预置 *)
FC_DL_AlarmOnDelayStep := FALSE;
bConfirmed := FALSE; bRejectShort := FALSE; fElapsedNew := 0.0;

(* 段 1：域闸（周期/延时非法时按"不确认"保守输出） *)
IF (fDtS <= 0.0) OR (fDtS > DL_B5_DT_MAX_S) THEN RETURN; END_IF;
IF (fDelayS < 0.0) OR (fDelayS > DL_B5_DELAY_MAX_S) THEN RETURN; END_IF;
IF fElapsedS < 0.0 THEN RETURN; END_IF;

(* 段 2：原始位在→累加并封顶；原始位消失→清零并判瞬扰 *)
IF bRaw THEN
    fNext := fElapsedS + fDtS;
    IF fNext > fDelayS THEN fNext := fDelayS; END_IF;   // 封顶，避免无界增长 / cap
    fElapsedNew := fNext;
    IF fDelayS <= 0.0 THEN
        bConfirmed := TRUE;                             // 不延时：直通 / pass-through
    ELSE
        bConfirmed := fNext >= fDelayS;
    END_IF;
ELSE
    bRejectShort := (fElapsedS > 0.0) AND (fElapsedS < fDelayS);
    fElapsedNew := 0.0;
END_IF;

FC_DL_AlarmOnDelayStep := bConfirmed;
END_FUNCTION
