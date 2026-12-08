(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatSmTimeoutFrameCheck
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·EtherCAT·SM 超时
 * 功能 (Function)       :
 *   EtherCAT 同步管理器超时余量判定。
 *     margin = wd − last_cycle ；bTimeout = last_cycle > wd
 *   SM 看门狗触发后从站自动回 SAFEOP 并清输出，是最后一道通信安全防线；
 *   余量低于 20% 时就该查线缆/拓扑，而不是等它真的跳。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : iWdMs 取 ESC 0x0420；last_cycle 为实测 SM 周期
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fLastCycleMs   : REAL                     ｜ 实测 SM 周期 ms（0.1..100）
// [IN  ] fWdMs          : REAL                     ｜ 看门狗设定 ms（1..1000）
// [OUT ] bTimeout       : BOOL                     ｜ 已超时
// [OUT ] fMarginMs      : REAL                     ｜ 余量 ms
// [OUT ] bTight         : BOOL                     ｜ 余量 <20%
// [LOC ] fMarginPct     : REAL                     ｜ 余量百分比
// 计算口径 / formula:
//   margin = wd − last_cycle；timeout = last_cycle > wd
// 调用示例 / usage:
//   r := FC_DL_EthercatSmTimeoutFrameCheck(fLastCycleMs := 48.0, fWdMs := 100.0, bTimeout => FALSE,
//                fMarginMs => 52.0, bTight => FALSE);
//   // 周期 48 ms / 看门狗 100 ms → 余量 52 ms，不紧 → bTimeout=FALSE；fMarginMs=52.0；bTight=FALSE
// 扫描周期 / scan:  每周期调用（1~4 ms）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EthercatSmTimeoutFrameCheck : BOOL
VAR_INPUT
    fLastCycleMs   : REAL                      ;  // 实测 SM 周期 ms（0.1..100） / last SM cycle
    fWdMs          : REAL                      ;  // 看门狗设定 ms（1..1000） / watchdog setting
END_VAR
VAR_OUTPUT
    bTimeout       : BOOL                      ;  // 已超时 / timeout
    fMarginMs      : REAL                      ;  // 余量 ms / margin
    bTight         : BOOL                      ;  // 余量 <20% / margin tight
END_VAR
VAR
    fMarginPct     : REAL                      ;  // 余量百分比 / margin percent
END_VAR
VAR CONSTANT
    TIGHT_PCT                 : REAL     := 20.0             ;  // 余量告警阈值 % / tight threshold
END_VAR
bTimeout := fLastCycleMs > fWdMs;
fMarginMs := fWdMs - fLastCycleMs;

IF fWdMs > 0.0 THEN
    fMarginPct := fMarginMs / fWdMs * 100.0;
ELSE
    fMarginPct := 0.0;
END_IF;

bTight := (NOT bTimeout) AND (fMarginPct < 20.0);

FC_DL_EthercatSmTimeoutFrameCheck := NOT bTimeout;
END_FUNCTION
