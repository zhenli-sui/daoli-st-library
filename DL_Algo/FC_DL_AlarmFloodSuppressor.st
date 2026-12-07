(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmFloodSuppressor
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警诊断·报警洪水抑制
 * 功能 (Function)       :
 *   报警洪水抑制：单位窗口内新报警数超阈值即判洪水，只放行前 nMax 条，
 *      丢弃数累计；丢弃量超预算时转严格模式（只放行半数），把 HMI 刷新留给根因。
 *      为什么不能简单"全屏蔽"：全屏蔽会把真正的首出故障一起吞掉，
 *      现场表现为"画面不报、设备已停"，比洪水更难查。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 第 9.3 节报警洪水与抑制、EEMUA 191 第 5 章、IEC 62682 第 9 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT
 * 接口约定 (Contract)   : 输入窗口内新报警数、阈值、丢弃预算，输出是否洪水、放行条数、丢弃数、是否严格模式
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nNewInWindow   : INT      ｜ 窗口内新报警数
// [IN  ] fWindowS       : REAL     ｜ 统计窗口 s
// [IN  ] nMaxPerWindow  : INT      ｜ 放行上限 条
// [IN  ] nDropBudget    : INT      ｜ 丢弃预算 条
// [OUT ] bFlood         : BOOL     ｜ 判为洪水
// [OUT ] nAllow         : INT      ｜ 放行条数
// [OUT ] nDropped       : INT      ｜ 丢弃条数
// [OUT ] bStrict        : BOOL     ｜ 严格模式
// [LOC ] nOver          : INT      ｜ 超出量
// 计算口径 / formula:
//   n>max → 洪水，丢弃 = n−max，严格 = 丢弃>预算，放行 = max（严格时 floor(max/2)）
// 调用示例 / usage:
//   bV := FC_DL_AlarmFloodSuppressor(nNewInWindow := 120, fWindowS := 10.0, nMaxPerWindow := 20,
//                 nDropBudget := 50, bFlood => TRUE, nAllow => 10,
//                 nDropped => 100, bStrict => TRUE);
//         // 120 条超 20 上限、丢弃 100 超预算 50：洪水 + 严格模式放行 10：bFlood=TRUE；nAllow=10；nDropped=100；bStrict=TRUE
// 扫描周期 / scan:  每 1 s 统计任务调用一次；进入/退出洪水由调用方用 bFlood 做 40% 回差保持
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmFloodSuppressor : BOOL
VAR_INPUT
    nNewInWindow   : INT                     ;  // 窗口内新报警数 / New alarms
    fWindowS       : REAL                    ;  // 统计窗口 s / Window seconds
    nMaxPerWindow  : INT                     ;  // 放行上限 条 / Max per window
    nDropBudget    : INT                     ;  // 丢弃预算 条 / Drop budget
END_VAR
VAR_OUTPUT
    bFlood         : BOOL                    ;  // 判为洪水 / Flood
    nAllow         : INT                     ;  // 放行条数 / Allowed
    nDropped       : INT                     ;  // 丢弃条数 / Dropped
    bStrict        : BOOL                    ;  // 严格模式 / Strict mode
END_VAR
VAR
    nOver          : INT                     ;  // 超出量 / Excess
END_VAR
VAR CONSTANT
    DL_B5_MAX_ALARM_WIN       : INT      := 500              ;  // 单窗口报警数硬上限 / Hard alarm cap
    DL_B5_WIN_MIN_S           : REAL     := 0.5              ;  // 最小窗口 s / Min window
END_VAR
(* 段 0：出口预置 *)
FC_DL_AlarmFloodSuppressor := FALSE;
bFlood := FALSE; nAllow := 0; nDropped := 0; bStrict := FALSE;

(* 段 1：域闸 *)
IF fWindowS < DL_B5_WIN_MIN_S THEN RETURN; END_IF;
IF (nMaxPerWindow <= 0) OR (nMaxPerWindow > DL_B5_MAX_ALARM_WIN) THEN RETURN; END_IF;
IF (nDropBudget < 0) OR (nNewInWindow < 0) THEN RETURN; END_IF;
IF nNewInWindow > DL_B5_MAX_ALARM_WIN THEN RETURN; END_IF;

(* 段 2：未超阈值 → 全放行 *)
IF nNewInWindow <= nMaxPerWindow THEN
    nAllow := nNewInWindow;
    FC_DL_AlarmFloodSuppressor := FALSE;
    RETURN;
END_IF;

(* 段 3：超阈值 → 洪水，按预算决定是否严格 *)
nOver := nNewInWindow - nMaxPerWindow;
nDropped := nOver;
bFlood := TRUE;
bStrict := nOver > nDropBudget;
IF bStrict THEN
    nAllow := nMaxPerWindow / 2;            // 严格模式放行减半 / halve
ELSE
    nAllow := nMaxPerWindow;
END_IF;

FC_DL_AlarmFloodSuppressor := bFlood;
END_FUNCTION
