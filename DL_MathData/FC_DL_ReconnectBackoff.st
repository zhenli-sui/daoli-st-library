(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReconnectBackoff
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 通信链路重连的指数退避 + 确定性抖动。断线后立刻重连会在交换机
 *                         端口抖动或对端重启时形成「连接风暴」，几百个节点同时重连能把
 *                         网关打死；而纯指数退避又会让恢复延迟长达数十秒。本件给出
 *                         base×2^n 封顶 + 按节点地址派生的抖动，既错峰又不引入随机数
 *                         （PLC 上 RAND 各平台行为不一致，无法复现故障）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据以太网/串行网关重连的指数退避工程
 *                         惯例（同 TCP 重传退避思想）与 IEC 61131-3 第 3 版整数语义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；无 RAND 依赖。
 * 接口约定 (Contract)   : nAttempt ≤0 视作第 1 次；nAttempt 超过 16 按 16 计，防止左移溢出；
 *                         nBaseMs 建议 200~2000；抖动幅度为 base/4，由 nSeed 决定；
 *                         输出 nDelayMs 已含抖动且不超过 nMaxMs。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nAttempt : INT ｜ 连续失败次数（从 1 开始）
// [IN   ] nBaseMs  : DINT ｜ 基础延时，如 500
// [IN   ] nMaxMs   : DINT ｜ 延时上限，如 30000
// [IN   ] nSeed    : INT ｜ 抖动种子，建议用站号/节点 ID，保证同站可复现
// [OUT  ] bCapped  : BOOL ｜ 已触及上限（可据此上报告警）
// [OUT  ] nJitterMs: INT ｜ 本次实际加入的抖动
// [RET  ] 延时 ms  : DINT
// 计算口径 / formula: raw = base * 2^(min(attempt,16)-1)；raw = min(raw, max)；
//   jitter = (seed*37 + attempt*11) MOD (base/4 + 1)；result = min(raw + jitter, max)
// 调用示例 / usage: nD := FC_DL_ReconnectBackoff(nAttempt := fbLink.nFail, nBaseMs := 500,
//   nMaxMs := 30000, nSeed := 17, bCapped => bCap, nJitterMs => nJ);
//   tonReconnect(IN := TRUE, PT := DINT_TO_TIME(nD));
// 扫描周期 / scan:  FUNCTION 无状态；每次进入重连等待时调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ReconnectBackoff : DINT
VAR_INPUT
    nAttempt : INT;
    nBaseMs  : DINT;
    nMaxMs   : DINT;
    nSeed    : INT;
END_VAR
VAR_OUTPUT
    bCapped   : BOOL;
    nJitterMs : INT;
END_VAR
VAR
    n       : INT;
    raw     : DINT;
    dwOne   : DWORD;
    dwShift : DWORD;
    nSpan   : INT;
    nJit    : INT;
    nRes    : DINT;
END_VAR

bCapped := FALSE;
nJitterMs := 0;
FC_DL_ReconnectBackoff := nBaseMs;

IF nBaseMs <= 0 THEN
    nBaseMs := 100;
END_IF;
IF nMaxMs < nBaseMs THEN
    nMaxMs := nBaseMs;
END_IF;

n := nAttempt;
IF n < 1 THEN
    n := 1;
END_IF;
IF n > 16 THEN
    n := 16;
END_IF;

(* 2^(n-1)：用 DWORD 移位变量，规避字面量被推断成 DINT 的编译约束 *)
dwOne := 16#00000001;
dwShift := SHL(dwOne, n - 1);
raw := DWORD_TO_DINT(dwShift) * nBaseMs;

IF raw > nMaxMs THEN
    raw := nMaxMs;
    bCapped := TRUE;
END_IF;

(* 确定性抖动：同站同尝试次数得到同一值，便于复现 *)
nSpan := DINT_TO_INT(nBaseMs / 4);
IF nSpan < 1 THEN
    nSpan := 1;
END_IF;
nJit := ((nSeed * 37) + (n * 11)) MOD (nSpan + 1);
IF nJit < 0 THEN
    nJit := nJit + nSpan + 1;
END_IF;
nJitterMs := nJit;

nRes := raw + nJit;
IF nRes > nMaxMs THEN
    nRes := nMaxMs;
    nJitterMs := 0;
END_IF;

FC_DL_ReconnectBackoff := nRes;

END_FUNCTION
