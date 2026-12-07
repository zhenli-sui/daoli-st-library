(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdsFrameP2TimeoutCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·车辆诊断与标定
 * 功能 (Function)       :
 *   UDS 两段超时判定（P2=50 ms / P2*=5000 ms）：
 *      请求发出后 P2 内未收到任一响应 → 超时；一旦收到 0x78（PENDING），
 *      计时窗口整体切到 P2*，此后每多收一个 0x78 就再续一个 P2*。
 *      两段必须分开计：用统一 5 s 会让正常的 50 ms 时序失去意义（无法发现慢从站）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 已等待 ms、P2、P2*、是否已收到 0x78；输出超时、阶段 1/2、剩余 ms
 * 轮次 (Round)          : AUTHOR-R151 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fElapsedMs       : REAL                       ｜ 本次等待已耗时 ms
// [IN  ] fP2Ms            : REAL                       ｜ P2 时限 ms
// [IN  ] fP2StarMs        : REAL                       ｜ P2* 时限 ms
// [IN  ] bPendingSeen     : BOOL                       ｜ 已收到 0x78
// [IN  ] fSincePendingMs  : REAL                       ｜ 距最近一次 0x78 的 ms
// [OUT ] bTimeout         : BOOL                       ｜ 超时
// [OUT ] iPhase           : INT                        ｜ 1 等首响应 2 等终响应
// [OUT ] fRemainMs        : REAL                       ｜ 剩余时限 ms
// 计算口径 / formula: 阶段1: t>P2 且未见 0x78 → 超时；阶段2: t_last78 > P2* → 超时
// 调用示例 / usage:
//   bOk := FC_DL_UdsFrameP2TimeoutCheck(fElapsedMs := 60.0, fP2Ms := 50.0,
//           fP2StarMs := 5000.0, bPendingSeen := FALSE, fSincePendingMs := 0.0,
//           bTimeout => bT, iPhase => iP, fRemainMs => fR);
//   // 期望输出: bTimeout=TRUE iPhase=1 fRemainMs=0.0
// 扫描周期 / scan:  随报文到达事件处理；纯函数无状态，调用周期由通信任务决定（典型 1~10 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_UdsFrameP2TimeoutCheck : BOOL
VAR_INPUT
    fElapsedMs       : REAL                      ;  // 本次等待已耗时 ms / Elapsed time
    fP2Ms            : REAL                      ;  // P2 时限 ms / P2 timeout
    fP2StarMs        : REAL                      ;  // P2* 时限 ms / P2 extended timeout
    bPendingSeen     : BOOL                      ;  // 已收到 0x78 / Pending seen
    fSincePendingMs  : REAL                      ;  // 距最近一次 0x78 的 ms / Time since last pending
END_VAR
VAR_OUTPUT
    bTimeout         : BOOL                      ;  // 超时 / Timeout
    iPhase           : INT                       ;  // 1 等首响应 2 等终响应 / Wait phase
    fRemainMs        : REAL                      ;  // 剩余时限 ms / Remaining time
END_VAR

IF (fP2Ms <= 0.0) OR (fP2StarMs < fP2Ms) THEN
    bTimeout := TRUE; iPhase := 0; fRemainMs := 0.0;
    FC_DL_UdsFrameP2TimeoutCheck := FALSE;
    RETURN;
END_IF;

IF bPendingSeen THEN
    iPhase := 2;
    fRemainMs := fP2StarMs - fSincePendingMs;
    bTimeout := fRemainMs <= 0.0;
ELSE
    iPhase := 1;
    fRemainMs := fP2Ms - fElapsedMs;
    bTimeout := fRemainMs <= 0.0;
END_IF;

IF fRemainMs < 0.0 THEN fRemainMs := 0.0; END_IF;

FC_DL_UdsFrameP2TimeoutCheck := bTimeout = FALSE;

END_FUNCTION
