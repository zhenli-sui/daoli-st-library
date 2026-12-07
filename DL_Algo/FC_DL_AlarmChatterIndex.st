(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmChatterIndex
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·抖动抑制
 * 功能 (Function)       :
 *   单点报警的抖动判定：窗口内翻转率超限且最短保持时间过短，两条同时成立才判抖动。
 *      只用翻转率会误杀"班次交接集中启停"的正常报警；只用最短保持时间会漏掉
 *      "慢速来回"（每 10 s 翻一次、每次 3 s）的粘连触点。两条与判才落抖动，
 *      抖动件应转"搁置 + 维修工单"，而不是加重试或拉长延时。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 附录 B 抖动报警（chattering）判据、EEMUA 191 第 6 章重复报警、IEC 62682 第 10 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入窗口内翻转次数、窗口长度、翻转率上限与最短保持时间，输出折算每小时翻转率与抖动结论
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nTransitions   : INT      ｜ 窗口内翻转次数
// [IN  ] fWindowS       : REAL     ｜ 窗口长度 s
// [IN  ] fRateLimitPerH : REAL     ｜ 翻转率上限 次/h
// [IN  ] fMinOnS        : REAL     ｜ 最短保持时间 s
// [IN  ] fMinOnLimitS   : REAL     ｜ 最短保持下限 s
// [OUT ] fRatePerH      : REAL     ｜ 折算翻转率 次/h
// [OUT ] bChattered     : BOOL     ｜ 判为抖动
// [OUT ] bOk            : BOOL     ｜ 输入有效
// [LOC ] fRate          : REAL     ｜ 翻转率中间量
// 计算口径 / formula:
//   rate = n/window×3600；抖动 = (rate > limit) AND (minOn < minOnLimit)
// 调用示例 / usage:
//   bV := FC_DL_AlarmChatterIndex(nTransitions := 40, fWindowS := 3600.0, fRateLimitPerH := 30.0,
//                 fMinOnS := 1.5, fMinOnLimitS := 2.0, fRatePerH => 40.0,
//                 bChattered => TRUE, bOk => TRUE);
//         // 40 次/h 超 30 上限且最短保持 1.5 s < 2.0 s：判抖动：fRatePerH=40.0；bChattered=TRUE；bOk=TRUE
// 扫描周期 / scan:  每 1~5 s 由报警统计任务调用；窗口滚动与计数在调用方完成，本件只做判据
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmChatterIndex : BOOL
VAR_INPUT
    nTransitions   : INT                     ;  // 窗口内翻转次数 / Transitions in window
    fWindowS       : REAL                    ;  // 窗口长度 s / Window seconds
    fRateLimitPerH : REAL                    ;  // 翻转率上限 次/h / Rate limit per hour
    fMinOnS        : REAL                    ;  // 最短保持时间 s / Shortest on-time
    fMinOnLimitS   : REAL                    ;  // 最短保持下限 s / Min on-time limit
END_VAR
VAR_OUTPUT
    fRatePerH      : REAL                    ;  // 折算翻转率 次/h / Rate per hour
    bChattered     : BOOL                    ;  // 判为抖动 / Chattering
    bOk            : BOOL                    ;  // 输入有效 / Inputs valid
END_VAR
VAR
    fRate          : REAL                    ;  // 翻转率中间量 / Rate scratch
END_VAR
VAR CONSTANT
    DL_B5_WIN_MIN_S           : REAL     := 10.0             ;  // 最小统计窗口 s / Min window
    DL_B5_WIN_MAX_S           : REAL     := 3600.0           ;  // 最大统计窗口 s / Max window
    DL_B5_RATE_MAX            : REAL     := 10000.0          ;  // 翻转率上限保护 次/h / Rate hard limit
END_VAR
(* 段 0：出口预置 *)
FC_DL_AlarmChatterIndex := FALSE;
fRatePerH := 0.0; bChattered := FALSE; bOk := FALSE;

(* 段 1：域闸（窗口为 0 时禁止除法） *)
IF (fWindowS < DL_B5_WIN_MIN_S) OR (fWindowS > DL_B5_WIN_MAX_S) THEN RETURN; END_IF;
IF (fRateLimitPerH <= 0.0) OR (fRateLimitPerH > DL_B5_RATE_MAX) THEN RETURN; END_IF;
IF nTransitions < 0 THEN RETURN; END_IF;
IF fMinOnS < 0.0 THEN RETURN; END_IF;

(* 段 2：折算每小时翻转率 *)
fRate := INT_TO_REAL(nTransitions) / fWindowS * 3600.0;
fRatePerH := fRate;
bOk := TRUE;

(* 段 3：双判据与（率超限 且 保持时间过短） *)
bChattered := (fRate > fRateLimitPerH) AND (fMinOnS < fMinOnLimitS);

FC_DL_AlarmChatterIndex := bChattered;
END_FUNCTION
