(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DistSectionIsolateSeq
 * 类型 (Type)           : FB（配电区段故障隔离与恢复就绪判定）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 线路跳闸后，依据各区段故障标志做「选择性」判断：只有一个
 *                         区段报故障才自动隔离该段并恢复上游；零个或多个区段同时报
 *                         故障时，说明选择元件不可信，转人工处理而不是盲切。
 *                         现场价值：无选择性时自动逐段试送是配网最常见的扩大事故方式；
 *                         宁可停下来说「无法选择」，也不要猜。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50062（电力装置继电保护
 *                         与自动装置：故障区段判别与重合闸闭锁）与 DL/T 5153 关于
 *                         选择性切除的原则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；rDt 秒积分。
 * 接口约定 (Contract)   : bTrip 取上升沿启动；区段编号从 1 开始（0 表示上游进线）。
 *                         远程通道不可用时不允许自动隔离，直接判失败并提示现场操作。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] bTrip      : BOOL ｜ 保护跳闸信号（上升沿启动）
// [IN   ] nZones     : INT ｜ 区段数 1..6
// [IN   ] abZoneFlag : ARRAY[0..5] OF BOOL ｜ 各区段故障标志
// [IN   ] bRemoteOk  : BOOL ｜ 远程操作通道可用
// [IN   ] rDt        : REAL ｜ 扫描间隔（秒）
// [IN   ] rConfirmSec: REAL ｜ 隔离命令确认时间（秒）
// [OUT  ] nIsolatedZone : INT ｜ 被隔离区段号（1 起；-1 未隔离）
// [OUT  ] bIsolated     : BOOL ｜ 已隔离
// [OUT  ] bRestoreReady : BOOL ｜ 可恢复上游供电（其余区段无故障且通道正常）
// [OUT  ] nState        : INT ｜ 0 空闲 / 1 判别 / 2 隔离中 / 3 已隔离 / 4 失败转人工
// [OUT  ] bNoSelect     : BOOL ｜ 无选择性（0 个或多个区段报故障）
// [OUT  ] bIsolateCmd   : BOOL ｜ 隔离命令（保持到确认或失败）
// [OUT  ] rElapsed      : REAL ｜ 当前状态已持续秒数
// 计算口径 / formula: 故障区段计数 = Σ abZoneFlag[0..nZones-1]；=1 才自动隔离
// 调用示例 / usage: fbIso(bEn := TRUE, bTrip := bProtTrip, nZones := 5,
//   abZoneFlag := abZf, bRemoteOk := bCommOk, rDt := rScanDt, rConfirmSec := 8.0);
//   IF fbIso.bNoSelect THEN 弹「无法判别区段，请人工确认」 END_IF
// 扫描周期 / scan:    每周期调用（建议 100~200 ms 级），rDt 与任务周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DistSectionIsolateSeq
VAR_INPUT
    bEn         : BOOL;
    bTrip       : BOOL;
    nZones      : INT;
    abZoneFlag  : ARRAY[0..5] OF BOOL;
    bRemoteOk   : BOOL;
    rDt         : REAL;
    rConfirmSec : REAL;
END_VAR
VAR_OUTPUT
    nIsolatedZone : INT;
    bIsolated     : BOOL;
    bRestoreReady : BOOL;
    nState        : INT;
    bNoSelect     : BOOL;
    bIsolateCmd   : BOOL;
    rElapsed      : REAL;
END_VAR
VAR
    bFirst : BOOL;
    bPrev  : BOOL;
    rStep  : REAL;
    rCfm   : REAL;
    i      : INT;
    nN     : INT;
    nHit   : INT;
    nIdx   : INT;
    nOther : INT;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    nIsolatedZone := -1;
    bIsolated := FALSE;
    bRestoreReady := FALSE;
    nState := 0;
    bNoSelect := FALSE;
    bIsolateCmd := FALSE;
    rElapsed := 0.0;
    bPrev := FALSE;
END_IF;

rStep := rDt;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF;
rCfm := rConfirmSec;
IF rCfm < 0.0 THEN
    rCfm := 0.0;
END_IF;

nN := nZones;
IF nN < 1 THEN
    nN := 1;
END_IF;
IF nN > 6 THEN
    nN := 6;
END_IF;

IF NOT bEn THEN
    nState := 0;
    bIsolateCmd := FALSE;
    bNoSelect := FALSE;
    bRestoreReady := FALSE;
    bPrev := bTrip;
    RETURN;
END_IF;

(* 跳闸上升沿启动判别 *)
IF bTrip AND NOT bPrev THEN
    nState := 1;
    nIsolatedZone := -1;
    bIsolated := FALSE;
    bNoSelect := FALSE;
    bIsolateCmd := FALSE;
    bRestoreReady := FALSE;
    rElapsed := 0.0;
END_IF;
bPrev := bTrip;

CASE nState OF
0:
    bIsolateCmd := FALSE;

1:  (* 判别：只有一个区段报故障才可自动隔离 *)
    nHit := 0;
    nIdx := -1;
    i := 0;
    WHILE i < nN DO
        IF abZoneFlag[i] THEN
            nHit := nHit + 1;
            nIdx := i + 1;
        END_IF;
        i := i + 1;
    END_WHILE;

    IF nHit = 1 THEN
        nIsolatedZone := nIdx;
        IF bRemoteOk THEN
            nState := 2;
            rElapsed := 0.0;
        ELSE
            nState := 4;                       (* 通道不可用，转现场操作 *)
            bIsolateCmd := FALSE;
        END_IF;
    ELSE
        bNoSelect := TRUE;                     (* 0 个或多段同时报故障：不可信 *)
        nState := 4;
        bIsolateCmd := FALSE;
    END_IF;

2:  (* 隔离中：发命令并等待确认时间 *)
    bIsolateCmd := TRUE;
    rElapsed := rElapsed + rStep;
    IF NOT bRemoteOk THEN
        bIsolateCmd := FALSE;
        nState := 4;
    ELSIF rElapsed >= rCfm THEN
        bIsolated := TRUE;
        nState := 3;
        rElapsed := 0.0;
    END_IF;

3:  (* 已隔离：判恢复就绪 *)
    bIsolateCmd := TRUE;
    bIsolated := TRUE;
    (* 其余区段是否仍有故障 *)
    nOther := 0;
    i := 0;
    WHILE i < nN DO
        IF abZoneFlag[i] AND ((i + 1) <> nIsolatedZone) THEN
            nOther := nOther + 1;
        END_IF;
        i := i + 1;
    END_WHILE;
    IF (nOther = 0) AND bRemoteOk THEN
        bRestoreReady := TRUE;
    ELSE
        bRestoreReady := FALSE;
    END_IF;

4:  (* 失败/转人工：清命令，保持状态供 HMI 显示 *)
    bIsolateCmd := FALSE;
    rElapsed := rElapsed + rStep;

ELSE
    nState := 0;
    bIsolateCmd := FALSE;
END_CASE;

END_FUNCTION_BLOCK
