(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatAlStateFrameClassify
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·EtherCAT·ESM 状态
 * 功能 (Function)       :
 *   EtherCAT 从站 ESM（AL 状态机）状态分类与下一合法状态。
 *     INIT(1) → PREOP(2) → SAFEOP(4) → OP(8)，仅允许逐级迁移。
 *   为什么不能只看"是否 OP"：SAFEOP 下从站已交换 PDO 但输出保持安全值，
 *   误判为 OP 会让使能信号提前下发，伺服在未对齐时上力。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ETG.1000 EtherCAT 规范、IEC 61158/61784 PROFINET、RFC 7252 CoAP、RFC 7641 Observe、LoRaWAN 1.0.3 规范、EnDat 2.2 手册
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : iAlState 取 ESC 寄存器 0x0130 低 4 位；只判不写
 * 轮次 (Round)          : AUTHOR-R159 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iAlState       : INT                      ｜ AL 状态码（1/2/4/8）
// [OUT ] bInit          : BOOL                     ｜ 处于 INIT
// [OUT ] bPreOp         : BOOL                     ｜ 处于 PREOP
// [OUT ] bSafeOp        : BOOL                     ｜ 处于 SAFEOP
// [OUT ] bOperational   : BOOL                     ｜ 处于 OP
// [OUT ] iNextHint      : INT                      ｜ 下一合法状态
// [LOC ] iS             : INT                      ｜ 限幅状态码
// 计算口径 / formula:
//   逐级迁移：1→2→4→8；bOperational = (state=8)
// 调用示例 / usage:
//   r := FC_DL_EthercatAlStateFrameClassify(iAlState := 8, bInit => FALSE, bPreOp => FALSE,
//                bSafeOp => FALSE, bOperational => TRUE, iNextHint => 1);
//   // AL=8 → OP，下一合法状态回 INIT(1) → bInit=FALSE；bPreOp=FALSE；bSafeOp=FALSE；bOperational=TRUE；iNextHint=1
// 扫描周期 / scan:  每 10~50 ms 调用（状态迁移需即时发现）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EthercatAlStateFrameClassify : BOOL
VAR_INPUT
    iAlState       : INT                       ;  // AL 状态码（1/2/4/8） / AL state
END_VAR
VAR_OUTPUT
    bInit          : BOOL                      ;  // 处于 INIT / in INIT
    bPreOp         : BOOL                      ;  // 处于 PREOP / in PREOP
    bSafeOp        : BOOL                      ;  // 处于 SAFEOP / in SAFEOP
    bOperational   : BOOL                      ;  // 处于 OP / in OP
    iNextHint      : INT                       ;  // 下一合法状态 / next legal state
END_VAR
VAR
    iS             : INT                       ;  // 限幅状态码 / clamped state
END_VAR
VAR CONSTANT
    AL_INIT                   : INT      := 1                ;  // INIT / init
    AL_PREOP                  : INT      := 2                ;  // PREOP / preop
    AL_SAFEOP                 : INT      := 4                ;  // SAFEOP / safeop
    AL_OP                     : INT      := 8                ;  // OP / op
END_VAR
iS := iAlState;
IF iS < 1 THEN iS := 1; END_IF;
IF iS > 8 THEN iS := 8; END_IF;

bInit := (iS = 1);
bPreOp := (iS = 2);
bSafeOp := (iS = 4);
bOperational := (iS = 8);

// 逐级迁移的下一状态；OP 回落到 INIT（重新配置）
CASE iS OF
1:  iNextHint := 2;
2:  iNextHint := 4;
4:  iNextHint := 8;
8:  iNextHint := 1;
ELSE
    iNextHint := 1;
END_CASE;

FC_DL_EthercatAlStateFrameClassify := bOperational;
END_FUNCTION
