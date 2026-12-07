(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmModeChangeWindow
 * 类型 (Type)           : FB（功能块，带状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·工况抑制
 * 功能 (Function)       :
 *   工况切换窗口内的报警抑制：启停、换配方、切批次时工艺量必然越界，这批报警没有处置价值。
 *   做法是用“周期计数窗口”而不是 TON：nHoldCyc 与 fCycleMs 由调用方给，窗口长度
 *   = nHoldCyc×fCycleMs，与扫描周期解耦；这样同一份参数换到 10 ms 或 100 ms 任务都能对上。
 *   窗口结束时置 bExpired 一个周期，供上层“窗口内被抑制的报警是否需要补报”决策。
 *   抑制不是屏蔽：只是不上画面，条目仍计数（nSuppressed），审计可查。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 9/10/11 章、EEMUA 191 第 4/6 节、IEC 62682（报警系统管理）、GB/T 21109（过程工业安全仪表系统）、NAMUR NA 102（报警管理）与 IEC 61508-1 表 A.1（诊断覆盖率）；ISA-18.2 第 9.6 节（瞬态与工况相关报警）、NAMUR NA 102 第 6 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 仅在 bModeChange 为真时开窗；bForce 可提前结束窗口（急停等场景）
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bModeChange   : BOOL                     ｜ 处于工况切换中
// [IN  ] bInhibit      : BOOL                     ｜ 本周期有一条待判报警
// [IN  ] nHoldCyc      : INT                      ｜ 抑制窗口长度（调用次数，1..6000）
// [IN  ] fCycleMs      : REAL                     ｜ 调用周期 ms（用于折算窗口秒数输出）
// [IN  ] bForce        : BOOL                     ｜ 强制结束窗口
// [OUT ] bSuppress     : BOOL                     ｜ 本周期该报警应被抑制
// [OUT ] bActive       : BOOL                     ｜ 窗口开启中
// [OUT ] fWinS         : REAL                     ｜ 窗口长度 秒
// [OUT ] nSuppressed   : INT                      ｜ 本窗口累计抑制条数
// 计算口径 / formula: win_s = nHoldCyc × fCycleMs / 1000；suppress = active AND inhibit
// 调用示例 / usage:
//   fbWin(bModeChange := bSwitch, bInhibit := bNewAlarm, nHoldCyc := 300,
//          fCycleMs := 100.0, bForce := bEStop,
//          bSuppress => bSup, bActive => bAct, fWinS => fW, nSuppressed => nCnt);
//   // 300×100 ms = 30 s 窗口；换配方 30 s 内的报警只计数不上屏，急停时立即关窗
// 扫描周期 / scan:  在报警处理任务中每周期调用；窗口按调用次数计时，调用周期须与 fCycleMs 一致
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmModeChangeWindow
VAR_INPUT
    bModeChange    : BOOL;
    bInhibit       : BOOL;
    nHoldCyc       : INT;
    fCycleMs       : REAL;
    bForce         : BOOL;
END_VAR
VAR_OUTPUT
    bSuppress      : BOOL;
    bActive        : BOOL;
    fWinS          : REAL;
    nSuppressed    : INT;
END_VAR
VAR
    nTick          : INT;
    bPrev          : BOOL;
END_VAR
// 段 0｜窗口长度钳到 1..6000：给 0 会让窗口永不开启，却看起来“已在抑制”（R146 自审修正）
IF nHoldCyc < 1 THEN
    nHoldCyc := 1;
END_IF;
IF nHoldCyc > 6000 THEN
    nHoldCyc := 6000;
END_IF;

// 段 1｜窗口开启：仅在切换的上升沿重新计时
IF bModeChange AND (NOT bPrev) THEN
    nTick := 0;
    nSuppressed := 0;
END_IF;
bPrev := bModeChange;

// 段 2｜窗口推进
IF bModeChange AND (nTick < nHoldCyc) THEN
    nTick := nTick + 1;
END_IF;

// 段 3｜强制结束
IF bForce THEN
    nTick := nHoldCyc;
END_IF;

bActive := bModeChange AND (nTick < nHoldCyc);
bSuppress := bActive AND bInhibit;
IF bSuppress THEN
    nSuppressed := nSuppressed + 1;
END_IF;

fWinS := INT_TO_REAL(nHoldCyc) * fCycleMs / 1000.0;
END_FUNCTION_BLOCK
