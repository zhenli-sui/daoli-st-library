(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PnCyclicDataFrameStatusDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   PROFINET IO 循环数据帧的 DataStatus / TransferStatus 位域判读。
 *     DataStatus：bit0 State（1=数据有效）、bit1 Redundancy、bit2 Primary、
 *     bit3 Backup、bit4-5 ProviderState（00 停止 / 01 运行）、bit6 ProblemIndicator。
 *     TransferStatus：bit0 = OK（1=本帧传输正常）、bit1-7 保留。
 *     为什么要同时看两个字节：只有 DataStatus 有效而 TransferStatus 不 OK，
 *     说明数据是上一周期的旧值（保持最后值），此时"看起来正常"的数值最危险——
 *     压力、位置都还停在旧值上，联锁不会动作。
 *     本件只解码位域，不做故障判定与安全动作。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 两字节均为原始位域，不做符号解释
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byDataStatus   : BYTE                   ｜ 数据状态字节
// [IN  ] byTransferStatus : BYTE                   ｜ 传输状态字节
// [OUT ] bDataValid     : BOOL                   ｜ 数据有效位（bit0）
// [OUT ] bRedundant     : BOOL                   ｜ 冗余位（bit1）
// [OUT ] bPrimary       : BOOL                   ｜ 主用位（bit2）
// [OUT ] bBackup        : BOOL                   ｜ 备用位（bit3）
// [OUT ] nProviderState : INT                    ｜ 供应者状态 bit4..5
// [OUT ] bProblem       : BOOL                   ｜ 问题指示（bit6）
// [OUT ] bTransferOk    : BOOL                   ｜ 本帧传输正常（bit0）
// [OUT ] bStaleRisk     : BOOL                   ｜ 数据有效但传输不 OK（疑旧值）
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: valid = DS.0 ；prov = (DS >> 4) & 3 ；stale = valid AND NOT TS.0
// 调用示例 / usage:
//   bV := FC_DL_PnCyclicDataFrameStatusDecode(byDataStatus := 16#11, byTransferStatus := 16#00,
//             bDataValid => bD, bRedundant => bR, bPrimary => bP, bBackup => bB, nProviderState => nPr,
//             bProblem => bPb, bTransferOk => bT, bStaleRisk => bS, bOk => bOk);
//     // 数据有效、供应者运行，但传输不 OK → bStaleRisk = TRUE（保持旧值）
// 扫描周期 / scan:  每个循环数据帧到达后一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PnCyclicDataFrameStatusDecode : BOOL
VAR_INPUT
    byDataStatus   : BYTE                  ;  // 数据状态字节 / Data status byte
    byTransferStatus : BYTE                  ;  // 传输状态字节 / Transfer status byte
END_VAR
VAR_OUTPUT
    bDataValid     : BOOL                  ;  // 数据有效位（bit0） / Data valid bit
    bRedundant     : BOOL                  ;  // 冗余位（bit1） / Redundancy bit
    bPrimary       : BOOL                  ;  // 主用位（bit2） / Primary bit
    bBackup        : BOOL                  ;  // 备用位（bit3） / Backup bit
    nProviderState : INT                   ;  // 供应者状态 bit4..5 / Provider state bits
    bProblem       : BOOL                  ;  // 问题指示（bit6） / Problem indicator
    bTransferOk    : BOOL                  ;  // 本帧传输正常（bit0） / Frame transfer OK
    bStaleRisk     : BOOL                  ;  // 数据有效但传输不 OK（疑旧值） / Valid data with a failed transfer
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_PN_BIT0           : BYTE       := 16#01         ;  // bit0 掩码 / Bit zero mask
    DL_PN_BIT1           : BYTE       := 16#02         ;  // bit1 掩码 / Bit one mask
    DL_PN_BIT2           : BYTE       := 16#04         ;  // bit2 掩码 / Bit two mask
    DL_PN_BIT3           : BYTE       := 16#08         ;  // bit3 掩码 / Bit three mask
    DL_PN_BIT6           : BYTE       := 16#40         ;  // bit6 掩码 / Bit six mask
    DL_PN_PROV_MASK      : BYTE       := 16#30         ;  // 供应者状态掩码 / Provider state mask
    DL_PN_SHIFT4         : INT        := 4             ;  // 供应者状态右移量 / Provider state shift
END_VAR

(* 段 0：出口预置 *)
FC_DL_PnCyclicDataFrameStatusDecode := FALSE;
bOk := FALSE;
bDataValid := FALSE; bRedundant := FALSE; bPrimary := FALSE; bBackup := FALSE;
bProblem := FALSE; bTransferOk := FALSE; bStaleRisk := FALSE;
nProviderState := 0;

(* 段 1：全域闸（两个字节都是位域，全 1 视为未初始化读回） *)
IF (byDataStatus = 16#FF) AND (byTransferStatus = 16#FF) THEN RETURN; END_IF;

(* 段 2：位域解码 *)
bDataValid := (byDataStatus AND DL_PN_BIT0) <> 16#00;                    // 数据有效 / Data valid
bRedundant := (byDataStatus AND DL_PN_BIT1) <> 16#00;                    // 冗余 / Redundancy
bPrimary := (byDataStatus AND DL_PN_BIT2) <> 16#00;                      // 主用 / Primary
bBackup := (byDataStatus AND DL_PN_BIT3) <> 16#00;                       // 备用 / Backup
nProviderState := BYTE_TO_INT(SHR(byDataStatus AND DL_PN_PROV_MASK, DL_PN_SHIFT4));  // 供应者状态 / Provider state
bProblem := (byDataStatus AND DL_PN_BIT6) <> 16#00;                      // 问题指示 / Problem indicator
bTransferOk := (byTransferStatus AND DL_PN_BIT0) <> 16#00;               // 传输正常 / Transfer OK

(* 段 3：旧值风险（有效位已置但传输失败，从站保持最后值） *)
bStaleRisk := bDataValid AND (NOT bTransferOk);                          // 旧值风险 / Stale value risk
bOk := TRUE;
FC_DL_PnCyclicDataFrameStatusDecode := bOk;

END_FUNCTION
