(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SorterRecircCtrl
 * 类型 (Type)           : FB（回圈计数 + 例外出口判定）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 分拣机「回圈件」控制。包裹在目标格口错过落包窗口后不会消失，它
 *                         会绕环一圈再来；绕两圈还算正常，绕到第五圈就会占满整条环线、把
 *                         新件全堵在导入台，最后表现为「分拣机突然全线停」。本件给每个回
 *                         圈件计次，超过上限强制送例外口，并把当前回圈总数报给上层限流。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据交叉带/翻盘分拣机的回圈（recirculation）
 *                         处理与「例外件（exception item）强制出口」通行控制策略，以及
 *                         GB/T 18354 物流术语中分拣作业定义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；一维数组 + 计数。
 * 接口约定 (Contract)   : bUndiverted 为「本件未能在目标格口落下」的脉冲；bDivertedOk 为
 *                         正常落包脉冲（用于回圈数回落）；回圈数达到 nMaxRecirc 时输出
 *                         bSendException 单周期脉冲，并由上层在例外口落包后置 bCleared。
 *                         环线占用率 rLoopLoad 由 nInLoop/nLoopCapacity 折算（0~1）。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn           : BOOL ｜ 使能
// [IN   ] bUndiverted   : BOOL ｜ 未落包（绕环一圈回来）脉冲
// [IN   ] bDivertedOk   : BOOL ｜ 正常落包脉冲（环内件减少）
// [IN   ] bCleared      : BOOL ｜ 例外件已人工清除（环内件减少）
// [IN   ] nMaxRecirc    : INT ｜ 允许最大回圈圈数（如 3）
// [IN   ] nLoopCapacity : INT ｜ 环线容量（件），用于占用率折算
// [OUT  ] nRecircCount  : INT ｜ 当前件的回圈圈数
// [OUT  ] nInLoop       : INT ｜ 环线上在途回圈件数
// [OUT  ] bSendException: BOOL ｜ 强制送例外口（单周期脉冲）
// [OUT  ] bLoopFull     : BOOL ｜ 环线占用率 ≥ 阈值（上层应暂停导入）
// [OUT  ] rLoopLoad     : REAL ｜ 环线占用率 0~1
// [OUT  ] nExceptionTotal: DINT ｜ 累计例外件数
// 调用示例 / usage: fbRec(bEn := TRUE, bUndiverted := bMissPulse, bDivertedOk := bHitPulse,
//   bCleared := bManualClear, nMaxRecirc := 3, nLoopCapacity := 120);
//   IF fbRec.bLoopFull THEN bInductHold := TRUE; END_IF
// 扫描周期 / scan:  每周期调用一次；脉冲输入需由上层做单周期整形
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SorterRecircCtrl
VAR_INPUT
    bEn           : BOOL;
    bUndiverted   : BOOL;
    bDivertedOk   : BOOL;
    bCleared      : BOOL;
    nMaxRecirc    : INT;
    nLoopCapacity : INT;
END_VAR
VAR_OUTPUT
    nRecircCount   : INT;
    nInLoop        : INT;
    bSendException : BOOL;
    bLoopFull      : BOOL;
    rLoopLoad      : REAL;
    nExceptionTotal: DINT;
END_VAR
VAR
    nMax  : INT;
    nCap  : INT;
END_VAR

bSendException := FALSE;
bLoopFull := FALSE;
rLoopLoad := 0.0;

IF NOT bEn THEN
    RETURN;
END_IF;

nMax := nMaxRecirc;
IF nMax < 1 THEN
    nMax := 1;
END_IF;
nCap := nLoopCapacity;
IF nCap < 1 THEN
    nCap := 1;
END_IF;

(* 未落包：绕环回来一圈 *)
IF bUndiverted THEN
    nRecircCount := nRecircCount + 1;
    nInLoop := nInLoop + 1;

    IF nRecircCount >= nMax THEN
        bSendException := TRUE;                    (* 超限：不再等下一圈 *)
        nExceptionTotal := nExceptionTotal + 1;
        nRecircCount := 0;
    END_IF;
END_IF;

(* 正常落包 / 人工清除：环内件减少，回圈计数归零 *)
IF bDivertedOk OR bCleared THEN
    IF nInLoop > 0 THEN
        nInLoop := nInLoop - 1;
    END_IF;
    nRecircCount := 0;
END_IF;

IF nInLoop < 0 THEN
    nInLoop := 0;
END_IF;

rLoopLoad := INT_TO_REAL(nInLoop) / INT_TO_REAL(nCap);
IF rLoopLoad > 1.0 THEN
    rLoopLoad := 1.0;
END_IF;

(* 占用 70% 即认为环线将堵：留 30% 余量给正在落包的件 *)
bLoopFull := rLoopLoad >= 0.7;

END_FUNCTION_BLOCK
